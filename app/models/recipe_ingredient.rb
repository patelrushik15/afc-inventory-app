class RecipeIngredient < ApplicationRecord
  normalizes :unit, with: ->(value) { StripAttributes.strip(value) }

  attr_readonly :recipe_id
  belongs_to :recipe
  belongs_to :supply_item

  validates :quantity, numericality: {greater_than: 0}
end
