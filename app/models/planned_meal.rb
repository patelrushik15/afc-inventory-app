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

  # The calendar date of this meal: the day of its menu's week (week_of and the six days after it) that falls on
  # this meal's weekday. The menu's week normally starts on a Monday, but a copied week may start on another day.
  def date
    week_of = weekly_menu&.week_of
    return if week_of.nil? || day.blank?

    week_of + ((self.class.days.keys.index(day) - (week_of.cwday - 1)) % 7)
  end

  # Whether this meal is on today's date in the app's time zone (America/New_York).
  def today?
    date == Date.current
  end
end
