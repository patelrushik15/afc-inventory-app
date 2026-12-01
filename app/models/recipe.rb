class Recipe < ApplicationRecord
  normalizes :name, with: ->(value) { StripAttributes.strip(value, allow_empty: true) }
  normalizes :source_url, with: ->(value) { StripAttributes.strip(value) }

  enum :meal_type,
    {
      "breakfast" => "breakfast",
      "lunch" => "lunch",
      "dinner" => "dinner",
      "snack" => "snack"
    },
    validate: {allow_nil: true}

  attr_readonly :home_id, :created_by_id
  belongs_to :home, optional: true
  belongs_to :based_on, class_name: "Recipe", optional: true
  belongs_to :created_by, class_name: "User"
  has_many :main_recipe_standard_meals, class_name: "StandardMeal", foreign_key: "main_recipe_id", dependent: :restrict_with_error
  has_many :alternative_recipe_standard_meals, class_name: "StandardMeal", foreign_key: "alternative_recipe_id", dependent: :restrict_with_error
  has_many :main_recipe_planned_meals, class_name: "PlannedMeal", foreign_key: "main_recipe_id", dependent: :restrict_with_error
  has_many :alternative_recipe_planned_meals, class_name: "PlannedMeal", foreign_key: "alternative_recipe_id", dependent: :restrict_with_error
  has_many :proposed_main_recipe_menu_change_requests, class_name: "MenuChangeRequest", foreign_key: "proposed_main_recipe_id", dependent: :restrict_with_error
  has_many :proposed_alternative_recipe_menu_change_requests, class_name: "MenuChangeRequest", foreign_key: "proposed_alternative_recipe_id", dependent: :restrict_with_error
  has_many :ingredients, class_name: "RecipeIngredient", dependent: :delete_all
  has_many :recipes, foreign_key: "based_on_id", dependent: :nullify

  validates :name, presence: true
  validates :servings, numericality: {only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: 2147483647}
  validates :source_url, url: true, allow_nil: true
end
