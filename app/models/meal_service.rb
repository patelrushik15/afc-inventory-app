class MealService < ApplicationRecord
  normalizes :note, with: ->(value) { StripAttributes.strip(value) }

  attr_readonly :planned_meal_id, :served_by_id
  belongs_to :planned_meal
  validates :planned_meal, uniqueness: true, allow_nil: true
  belongs_to :served_by, class_name: "User"
  has_many :usage_logs, class_name: "InventoryLog", dependent: :restrict_with_error

  validates :served_at, presence: true
  validates :diners_main, numericality: {only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 2147483647}
  validates :diners_alternative, numericality: {only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 2147483647}
end
