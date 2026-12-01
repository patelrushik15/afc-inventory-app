# How many residents a meal slot is planned for when it has not been served (shared by shopping list generation and
# the expected vs actual usage report).
#
# Planned alternative diners A for a slot (day of week + meal) = the average alternative count Meal Served recorded
# for that slot at the home over the 4 weeks before `as_of` (only the weeks it was served), rounded up; 1 with no
# history. Main diners = census − A, not below 0. Alternatives are not capped by the census.
class PlannedDiners
  HISTORY = 4.weeks
  DEFAULT_ALTERNATIVE_DINERS = 1

  attr_reader :home, :as_of

  def initialize(home:, as_of:)
    @home = home
    @as_of = as_of
  end

  # {[day, meal] => planned alternative diners} for the slots with Meal Served history in the window.
  def alternative_history
    @alternative_history ||= MealService
      .joins(planned_meal: :weekly_menu)
      .where(weekly_menus: {home_id: home.id}, served_at: (as_of - HISTORY)...as_of)
      .group("planned_meals.day", "planned_meals.meal")
      .pluck("planned_meals.day", "planned_meals.meal", Arel.sql("SUM(meal_services.diners_alternative)"), Arel.sql("COUNT(*)"))
      .to_h { |day, meal, sum, count| [[day, meal], (BigDecimal(sum.to_s) / count).ceil] }
  end

  def alternative(planned_meal)
    alternative_history.fetch([planned_meal.day, planned_meal.meal], DEFAULT_ALTERNATIVE_DINERS)
  end

  def main(planned_meal, census_count)
    [census_count - alternative(planned_meal), 0].max
  end
end
