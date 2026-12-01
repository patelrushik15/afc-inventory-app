class WeeklyMenu < ApplicationRecord
  attr_readonly :home_id
  belongs_to :home
  belongs_to :standard_week, optional: true
  has_many :planned_meals, dependent: :destroy

  scope :newest_first, -> { order(week_of: :desc, id: :desc) }

  validates :week_of, presence: true
  validates :week_of, uniqueness: {scope: :home_id}

  # Saves a new weekly menu and, when it names a standard week, copies that week's meals into it (same day,
  # meal, main, and alternative) in one transaction. The copies are this home's own records: editing them
  # never changes the standard week or another home's menu.
  def save_with_standard_meals
    saved = self.class.transaction do
      raise ActiveRecord::Rollback unless save

      copy_standard_meals!
      true
    end
    saved || false
  end

  def copy_standard_meals!
    return if standard_week.nil?

    standard_week.standard_meals.order(:id).preload(:main_recipe, :alternative_recipe).each do |standard_meal|
      planned_meals.create!(day: standard_meal.day, meal: standard_meal.meal,
        main_recipe: standard_meal.main_recipe, alternative_recipe: standard_meal.alternative_recipe)
    end
  end
end
