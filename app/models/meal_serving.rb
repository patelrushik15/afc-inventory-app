# Marks one planned meal as served and records what it used.
#
# Staff enter how many residents ate the main recipe and how many ate the alternative. Each ingredient is
# scaled as quantity × diners ÷ servings for each recipe, summed by supply item, and rounded to 2 decimals.
# Logging creates the meal service and one Used inventory log per row in one transaction; each log's own
# callbacks lower the home's on hand, and any refused row (for example more than on hand) refuses everything.
# Only today's meals (in the app's time zone) can be served.
class MealServing
  include ActiveModel::Model

  Row = Data.define(:supply_item, :quantity, :sources)

  MAX_DINERS = 2_147_483_647

  attr_accessor :planned_meal, :served_by, :diners_main, :diners_alternative
  attr_reader :meal_service, :logs

  validates :diners_main, :diners_alternative, presence: true
  validates :diners_main, :diners_alternative,
    numericality: {only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: MAX_DINERS},
    allow_blank: true
  validate :someone_ate

  def self.human_attribute_name(attribute, options = {})
    I18n.t("activemodel.attributes.meal_serving.#{attribute}", default: MealService.human_attribute_name(attribute, options))
  end

  def home
    planned_meal.weekly_menu.home
  end

  def main_count
    Integer(diners_main.to_s, 10)
  end

  def alternative_count
    Integer(diners_alternative.to_s, 10)
  end

  def served?
    MealService.exists?(planned_meal_id: planned_meal.id)
  end

  # The ingredients this meal used at the entered counts, in recipe order, one row per supply item.
  def scaled_rows
    totals = {}
    [[planned_meal.main_recipe, main_count], [planned_meal.alternative_recipe, alternative_count]].each do |recipe, diners|
      next if diners.zero?

      recipe.ingredients.order(:id).preload(:supply_item).each do |ingredient|
        entry = totals[ingredient.supply_item_id] ||= {supply_item: ingredient.supply_item, quantity: BigDecimal(0), sources: []}
        entry[:quantity] += ingredient.quantity * diners / recipe.servings
        entry[:sources] |= [recipe.name]
      end
    end
    totals.values.filter_map do |entry|
      quantity = entry[:quantity].round(2)
      Row.new(supply_item: entry[:supply_item], quantity:, sources: entry[:sources]) if quantity.positive?
    end
  end

  # Logs exactly the given rows (each responds to supply_item and quantity). Returns true when the meal
  # service and every log were saved; otherwise nothing is saved and errors are on this object and on
  # each refused log in #logs.
  def log(rows)
    @logs = rows.map do |row|
      home.inventory_logs.build(kind: "used", supply_item: row.supply_item, quantity: row.quantity,
        logged_by: served_by, logged_on: Date.current, note: log_note)
    end
    return false unless valid?

    unless planned_meal.today?
      errors.add(:base, :not_today)
      return false
    end

    if served?
      errors.add(:base, :already_served)
      return false
    end

    saved = false
    ActiveRecord::Base.transaction do
      @meal_service = MealService.new(planned_meal:, served_by:, served_at: Time.current,
        diners_main: main_count, diners_alternative: alternative_count)
      unless @meal_service.save
        @meal_service.errors.full_messages.each { |message| errors.add(:base, message) }
        raise ActiveRecord::Rollback
      end

      @logs.each do |log|
        log.meal_service = @meal_service
        log.save
      end
      raise ActiveRecord::Rollback if @logs.any? { |log| log.errors.any? }

      saved = true
    end
    saved
  rescue ActiveRecord::RecordNotUnique
    errors.add(:base, :already_served)
    false
  end

  def refused_logs
    Array(logs).select { |log| log.errors.any? }
  end

  private

  def log_note
    I18n.t("meal_serving.log_note",
      day: I18n.t("enums.planned_meal.day.#{planned_meal.day}"),
      meal: I18n.t("enums.planned_meal.meal.#{planned_meal.meal}").downcase)
  end

  def someone_ate
    return if errors.any?
    return unless main_count.zero? && alternative_count.zero?

    errors.add(:base, :no_diners)
  end
end
