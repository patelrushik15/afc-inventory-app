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
end
