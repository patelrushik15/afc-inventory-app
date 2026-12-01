# Expected vs actual usage for one home and one Monday-start week.
#
# Expected, food: each served meal's recipes scaled by the diners Meal Served entered (main recipe × main diners ÷
# servings + alternative × alternative diners ÷ servings); each meal not yet served, the same with planned diners
# (PlannedDiners, as in shopping list generation: the latest census on or before the week's Monday, and the slot's
# recent average of alternative diners over the 4 weeks before that Monday, rounded up; 1 with no history).
# Plus each stock level's expected weekly usage (household items, and any item with it set).
# Actual: the sum of Used logs for the item at the home that week.
# A row is flagged when actual is more than 15% over expected, or expected is 0 and something was used.
class ExpectedUsageReport
  OVER_THRESHOLD = BigDecimal("0.15")

  Row = Data.define(:supply_item, :expected, :actual) do
    def difference
      actual - expected
    end

    def over?
      return actual.positive? if expected.zero?

      actual > expected * (1 + OVER_THRESHOLD)
    end

    # Percent over expected, rounded; nil when nothing was expected.
    def percent_over
      return if expected.zero?

      (difference / expected * 100).round
    end
  end

  attr_reader :home, :week_of, :query

  def initialize(home:, week_of:, query: nil)
    @home = home
    @week_of = week_of
    @query = query.to_s.strip
  end

  def week
    week_of..(week_of + 6)
  end

  def in_progress?
    week.cover?(Date.current)
  end

  def census
    return @census if defined?(@census)

    @census = home.census_entries.where(effective_on: ..week_of).newest_first.first
  end

  def rows
    @rows ||= begin
      expected = expected_quantities
      actual = actual_quantities
      ids = expected.keys | actual.keys
      items = SupplyItem.where(id: ids)
      items = items.where(SupplyItem.arel_table[:name].matches("%#{SupplyItem.sanitize_sql_like(query.delete("\0"))}%")) if query.present?
      items.in_order_of(:storage_type, SupplyItem.storage_types.keys).order(:name, :id).map do |item|
        Row.new(supply_item: item, expected: expected.fetch(item.id, BigDecimal(0)).round(2), actual: actual.fetch(item.id, BigDecimal(0)))
      end
    end
  end

  # Meals in the week that were planned but have no estimate because the home has no census on or before the week.
  def unestimated_meals?
    census.nil? && planned_meals.any? { |planned_meal| planned_meal.meal_service.nil? }
  end

  private

  def planned_meals
    @planned_meals ||= PlannedMeal.joins(:weekly_menu)
      .where(weekly_menus: {home_id: home.id, week_of: (week_of - 6)..(week_of + 6)})
      .preload(:weekly_menu, :meal_service, main_recipe: :ingredients, alternative_recipe: :ingredients)
      .to_a.select { |planned_meal| week.cover?(planned_meal.date) }
  end

  def expected_quantities
    totals = Hash.new { |hash, key| hash[key] = BigDecimal(0) }
    planned_diners = PlannedDiners.new(home:, as_of: week_of.in_time_zone)
    planned_meals.each do |planned_meal|
      service = planned_meal.meal_service
      diners = if service
        [service.diners_main, service.diners_alternative]
      elsif census
        [planned_diners.main(planned_meal, census.resident_count), planned_diners.alternative(planned_meal)]
      end
      next if diners.nil?

      [[planned_meal.main_recipe, diners[0]], [planned_meal.alternative_recipe, diners[1]]].each do |recipe, count|
        next if count.zero?

        recipe.ingredients.each { |ingredient| totals[ingredient.supply_item_id] += ingredient.quantity * count / recipe.servings }
      end
    end
    home.stock_levels.where.not(expected_weekly_usage: nil).pluck(:supply_item_id, :expected_weekly_usage).each do |item_id, usage|
      totals[item_id] += usage
    end
    totals
  end

  def actual_quantities
    home.inventory_logs.where(kind: "used", logged_on: week).group(:supply_item_id).sum(:quantity)
  end
end
