class InventoryLog < ApplicationRecord
  attribute :logged_on, default: -> { Date.current }

  normalizes :note, with: ->(value) { StripAttributes.strip(value) }

  enum :kind,
    {
      "used" => "used",
      "received" => "received"
    },
    validate: true
  validates :kind, presence: true

  attr_readonly :home_id, :supply_item_id, :logged_by_id, :meal_service_id, :purchase_order_id
  belongs_to :home
  belongs_to :supply_item
  belongs_to :logged_by, class_name: "User"
  belongs_to :meal_service, optional: true
  belongs_to :purchase_order, optional: true

  scope :newest_first, -> { order(logged_on: :desc, id: :desc) }

  validates :logged_on, presence: true
  validates :quantity, numericality: {greater_than: 0}
  validates :cost, numericality: {greater_than_or_equal_to: 0, less_than: 10**10}, allow_nil: true
  validates :cost, absence: true, unless: :received?

  # Saving or deleting a log moves the home's on-hand count for its item in the same transaction:
  # Used subtracts, Received adds, an edit applies the difference, and a delete reverses the log.
  # Development seeds set this on logs whose home's on-hand values were authored independently.
  attr_accessor :skip_on_hand_adjustment

  before_save :adjust_on_hand, unless: :skip_on_hand_adjustment
  before_destroy :reverse_on_hand, unless: :skip_on_hand_adjustment

  private

  def on_hand_effect(kind_value, quantity_value)
    return 0 if kind_value.blank? || quantity_value.blank?

    (kind_value == "received") ? quantity_value : -quantity_value
  end

  def adjust_on_hand
    previous = new_record? ? 0 : on_hand_effect(kind_in_database, quantity_in_database)
    change_on_hand(on_hand_effect(kind, quantity) - previous)
  end

  def reverse_on_hand
    change_on_hand(-on_hand_effect(kind_in_database, quantity_in_database))
  end

  # Locks the stock level row so concurrent logs for one item apply one after another. An item the home
  # has no stock level for counts as 0 on hand and gets one with default ordering rules when stock arrives.
  def change_on_hand(delta)
    return if delta.zero?

    stock_level = StockLevel.lock.find_by(home_id:, supply_item_id:)
    if stock_level.nil? && delta.positive?
      stock_level = StockLevel.create_or_find_by!(home_id:, supply_item_id:)
      stock_level.lock!
    end
    on_hand = stock_level&.on_hand || 0

    if (on_hand + delta).negative?
      errors.add(:quantity, :more_than_on_hand, on_hand: ActiveSupport::NumberHelper.number_to_rounded(on_hand, precision: 2, strip_insignificant_zeros: true))
      throw :abort
    end

    stock_level.update!(on_hand: on_hand + delta)
  end
end
