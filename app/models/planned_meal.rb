class PlannedMeal < ApplicationRecord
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

  attr_readonly :weekly_menu_id
  belongs_to :weekly_menu
  belongs_to :main_recipe, class_name: "Recipe"
  belongs_to :alternative_recipe, class_name: "Recipe"
  has_one :meal_service, dependent: :restrict_with_error
  has_many :change_requests, class_name: "MenuChangeRequest", dependent: :destroy

  validates :meal, uniqueness: {scope: [:weekly_menu_id, :day]}
end
