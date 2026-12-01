# The Reports examples from the implementation notes, on top of OrderScenarios#maple_week.
module ReportScenarios
  # Maple week of Dec 7 in progress: Monday lunch served 4 + 1 with its five Used logs, and 1 bottle of laundry
  # detergent used on Dec 7.
  def maple_week_in_progress
    scenario = maple_week
    lunch = scenario.planned_meals[:monday_lunch]
    carlos = create(:membership, home: scenario.home, role: "caregiver", user: create(:user, name: "Carlos Rivera")).user
    service = create(:meal_service, planned_meal: lunch, served_by: carlos, served_at: Time.zone.local(2026, 12, 7, 12, 5), diners_main: 4, diners_alternative: 1)
    {rice: 1, beans: "1.33", cheddar: "0.26", pasta: "0.13", milk: "0.03"}.each do |key, quantity|
      create(:inventory_log, home: scenario.home, supply_item: scenario.items[key], kind: "used", quantity: BigDecimal(quantity.to_s),
        logged_on: Date.new(2026, 12, 7), logged_by: carlos, meal_service: service)
    end
    create(:inventory_log, home: scenario.home, supply_item: scenario.items[:detergent], kind: "used", quantity: 1,
      logged_on: Date.new(2026, 12, 7), logged_by: carlos)
    scenario
  end

  # November 2026 at Maple and Birch: two Maple receipts with costs, Maple turkey and oats usage, Birch dish soap usage.
  def november_logs
    owner = create(:user, name: "Dana Okafor")
    maple = create(:home, owner:, name: "Maple House")
    birch = create(:home, owner:, name: "Birch House")
    item = ->(name, unit, storage_type) { create(:supply_item, owner:, name:, unit:, storage_type:) }
    items = {
      turkey: item.call("Frozen ground turkey", "lb", "frozen"), milk: item.call("Whole milk", "gallon", "refrigerated"),
      oats: item.call("Rolled oats", "lb", "pantry"), beans: item.call("Canned black beans", "can", "pantry"),
      dish_soap: item.call("Dish soap", "bottle", "household")
    }
    {turkey: [maple, 5], milk: [maple, 1], oats: [maple, 3], beans: [maple, 10], dish_soap: [birch, 2]}.each do |key, (home, on_hand)|
      create(:stock_level, home:, supply_item: items[key], on_hand:)
    end
    log = ->(home, key, kind, quantity, on, cost = nil) { create(:inventory_log, home:, supply_item: items[key], kind:, quantity:, cost:, logged_on: on, logged_by: owner) }
    log.call(maple, :turkey, "used", 2, Date.new(2026, 11, 24))
    log.call(maple, :milk, "received", 2, Date.new(2026, 11, 25), BigDecimal("7.98"))
    log.call(maple, :oats, "used", BigDecimal("1.5"), Date.new(2026, 11, 26))
    log.call(maple, :beans, "received", 6, Date.new(2026, 11, 27), BigDecimal("5.94"))
    log.call(birch, :dish_soap, "used", 1, Date.new(2026, 11, 26))
    log.call(maple, :milk, "received", 1, Date.new(2026, 12, 2), BigDecimal("3.99"))
    log.call(maple, :oats, "used", 1, Date.new(2026, 10, 31))
    {owner:, maple:, birch:, items:}
  end
end

RSpec.configure do |config|
  config.include ReportScenarios
end
