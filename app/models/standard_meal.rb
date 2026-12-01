class StandardMeal < ApplicationRecord
  enum :day,
    {
      "monday" => "monday",
      "tuesday" => "tuesday",
      "wednesday" => "wednesday",
      "thursday" => "thursday",
      "friday" => "friday",
      "saturday" => "saturday",
      "sunday" => "sunday"
    },
    validate: true
  validates :day, presence: true
  enum :meal,
    {
      "breakfast" => "breakfast",
      "lunch" => "lunch",
      "dinner" => "dinner",
      "snack" => "snack"
    },
    validate: true
  validates :meal, presence: true

  attr_readonly :standard_week_id
  belongs_to :standard_week
  belongs_to :main_recipe, class_name: "Recipe"
  belongs_to :alternative_recipe, class_name: "Recipe"

  validates :meal, uniqueness: {scope: [:standard_week_id, :day]}
end
