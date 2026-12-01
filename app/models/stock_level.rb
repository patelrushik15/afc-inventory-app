class StockLevel < ApplicationRecord
  attr_readonly :home_id, :supply_item_id
  belongs_to :home
  belongs_to :supply_item

  scope :low_stock, -> {
    Kernel.raise NotImplementedError,
      "stock_level.low_stock is not written yet. README.md describes it; spec/models/stock_level_spec.rb has a placeholder example for it."
  }

  validates :on_hand, numericality: {greater_than_or_equal_to: 0}
  validates :buffer_quantity, numericality: {greater_than_or_equal_to: 0}
  validates :pack_size, numericality: {greater_than: 0}
  validates :minimum_order_quantity, numericality: {greater_than_or_equal_to: 0}, allow_nil: true
  validates :expected_weekly_usage, numericality: {greater_than_or_equal_to: 0}, allow_nil: true
  validates :supply_item, uniqueness: {scope: :home_id}
end
