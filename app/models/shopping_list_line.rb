class ShoppingListLine < ApplicationRecord
  attr_readonly :shopping_list_id
  belongs_to :shopping_list
  belongs_to :supply_item

  validates :quantity_needed, numericality: {greater_than_or_equal_to: 0}
  validates :on_hand_at_generation, numericality: {greater_than_or_equal_to: 0}
  validates :packs_to_order, numericality: {only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 2147483647}
  validates :order_quantity, numericality: {greater_than_or_equal_to: 0}
  validates :received_quantity, numericality: {greater_than_or_equal_to: 0}
  validates :supply_item, uniqueness: {scope: :shopping_list_id}
end
