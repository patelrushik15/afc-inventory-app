class StockLevel < ApplicationRecord
  attr_readonly :home_id, :supply_item_id
  belongs_to :home
  belongs_to :supply_item

  # On hand at or below the buffer the home keeps.
  scope :low_stock, -> { where(arel_table[:on_hand].lteq(arel_table[:buffer_quantity])) }

  validates :on_hand, numericality: {greater_than_or_equal_to: 0}
  validates :buffer_quantity, numericality: {greater_than_or_equal_to: 0}
  validates :pack_size, numericality: {greater_than: 0}
  validates :minimum_order_quantity, numericality: {greater_than_or_equal_to: 0}, allow_nil: true
  validates :expected_weekly_usage, numericality: {greater_than_or_equal_to: 0}, allow_nil: true
  validates :supply_item, uniqueness: {scope: :home_id}

  def low_stock?
    on_hand.present? && buffer_quantity.present? && on_hand <= buffer_quantity
  end
end
