# Fills a draft shopping list from its week's weekly menu and the home's census.
#
# 1. Diners per meal slot (day + meal): R = the latest census on or before the list's week_of. Planned
#    alternative diners A = the average alternative count recorded by Meal Served for the same slot at the home
#    over the 4 weeks before generation (only the weeks it was served), rounded up; 1 with no history. Main
#    diners = R − A, not below 0.
# 2. Each planned meal adds its main recipe's ingredients × main diners ÷ servings and its alternative's × A ÷
#    servings, summed by supply item.
# 3. Each of the home's stock levels with an expected weekly usage adds that usage to its item's need.
# 4. PackOptimizer turns each need (rounded to 2 decimals) into packs using the home's ordering rules.
#
# Generating replaces a draft's lines in one transaction with the list locked; an approved list is refused.
class ShoppingListGeneration
  include ActiveModel::Model

  HISTORY = 4.weeks
  DEFAULT_ALTERNATIVE_DINERS = 1

  attr_reader :shopping_list, :generated_at

  validate :list_is_draft
  validate :week_has_menu
  validate :home_has_census

  def initialize(shopping_list, generated_at: Time.current)
    @shopping_list = shopping_list
    @generated_at = generated_at
  end

  def home
    shopping_list.home
  end

  def census
    return @census if defined?(@census)

    @census = home.census_entries.where(effective_on: ..shopping_list.week_of).newest_first.first
  end

  def weekly_menu
    return @weekly_menu if defined?(@weekly_menu)

    @weekly_menu = home.weekly_menus.find_by(week_of: shopping_list.week_of)
  end

  # {[day, meal] => planned alternative diners} for the slots with Meal Served history in the window.
  def alternative_history
    @alternative_history ||= MealService
      .joins(planned_meal: :weekly_menu)
      .where(weekly_menus: {home_id: home.id}, served_at: (generated_at - HISTORY)...generated_at)
      .group("planned_meals.day", "planned_meals.meal")
      .pluck("planned_meals.day", "planned_meals.meal", Arel.sql("SUM(meal_services.diners_alternative)"), Arel.sql("COUNT(*)"))
      .to_h { |day, meal, sum, count| [[day, meal], (BigDecimal(sum.to_s) / count).ceil] }
  end

  def alternative_diners(planned_meal)
    alternative_history.fetch([planned_meal.day, planned_meal.meal], DEFAULT_ALTERNATIVE_DINERS)
  end

  def main_diners(planned_meal)
    [census.resident_count - alternative_diners(planned_meal), 0].max
  end

  # {supply_item_id => need} from the week's recipes and expected weekly usage, rounded to 2 decimals.
  def needs
    @needs ||= begin
      requirements = []
      planned_meals.each do |planned_meal|
        [[planned_meal.main_recipe, main_diners(planned_meal)], [planned_meal.alternative_recipe, alternative_diners(planned_meal)]].each do |recipe, diners|
          next if diners.zero?

          recipe.ingredients.each do |ingredient|
            requirements << [ingredient.supply_item_id, ingredient.quantity * diners / recipe.servings]
          end
        end
      end
      stock_levels.each_value do |stock_level|
        requirements << [stock_level.supply_item_id, stock_level.expected_weekly_usage] if stock_level.expected_weekly_usage
      end
      PackOptimizer.consolidate(requirements).transform_values { |need| need.round(2) }
    end
  end

  def optimized_lines
    rules = stock_levels.transform_values do |stock_level|
      PackOptimizer::Rules.new(on_hand: stock_level.on_hand, buffer: stock_level.buffer_quantity,
        pack_size: stock_level.pack_size, minimum_order: stock_level.minimum_order_quantity)
    end
    PackOptimizer.new(rules).call(needs)
  end

  # Replaces the list's lines. Returns true, or false with errors and the list unchanged.
  def generate
    generated = false
    shopping_list.with_lock do
      next unless valid?

      lines = optimized_lines
      shopping_list.lines.delete_all
      lines.each do |line|
        shopping_list.lines.create!(supply_item_id: line.key, quantity_needed: line.need,
          on_hand_at_generation: line.on_hand, packs_to_order: line.packs, order_quantity: line.order_quantity)
      end
      generated = true
    end
    generated
  end

  private

  def planned_meals
    @planned_meals ||= weekly_menu.planned_meals.order(:id)
      .preload(main_recipe: :ingredients, alternative_recipe: :ingredients).to_a
  end

  def stock_levels
    @stock_levels ||= home.stock_levels.index_by(&:supply_item_id)
  end

  def list_is_draft
    errors.add(:base, :not_draft) unless shopping_list.draft?
  end

  def week_has_menu
    return if errors.any?

    errors.add(:base, :no_weekly_menu, week: I18n.l(shopping_list.week_of, format: :full_date)) if weekly_menu.nil?
  end

  def home_has_census
    return if errors.any?

    errors.add(:base, :no_census, week: I18n.l(shopping_list.week_of, format: :full_date)) if census.nil?
  end
end
