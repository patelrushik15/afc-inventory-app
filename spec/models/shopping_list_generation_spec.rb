require "rails_helper"

RSpec.describe ShoppingListGeneration do
  around do |example|
    travel_to(Time.zone.local(2026, 12, 3, 10)) { example.run }
  end

  def lines_by_name(shopping_list)
    shopping_list.lines.reload.preload(:supply_item).to_h do |line|
      [line.supply_item.name, line.attributes.slice("quantity_needed", "on_hand_at_generation", "packs_to_order", "order_quantity").symbolize_keys]
    end
  end

  # A past week's planned meal at the slot, served with the given alternative count.
  def serve(scenario, day:, meal:, week_of:, alternative:, served_at: nil)
    weekly_menu = WeeklyMenu.find_by(home: scenario.home, week_of:) || create(:weekly_menu, home: scenario.home, week_of:)
    planned_meal = create(:planned_meal, weekly_menu:, day:, meal:, main_recipe: scenario.recipes[:bowls], alternative_recipe: scenario.recipes[:pasta_bake])
    served_at ||= week_of.in_time_zone + 12.hours
    create(:meal_service, planned_meal:, served_by: scenario.owner, served_at:, diners_main: 3, diners_alternative: alternative)
  end

  it "fills Maple's Dec 7 list with the acceptance examples, planning 1 alternative and 4 main everywhere" do
    scenario = maple_week

    expect(described_class.new(scenario.shopping_list).generate).to be(true)

    lines = lines_by_name(scenario.shopping_list)
    expect(lines["Frozen ground turkey"]).to eq(quantity_needed: 1, on_hand_at_generation: 1, packs_to_order: 2, order_quantity: 2)
    expect(lines["Whole milk"]).to eq(quantity_needed: BigDecimal("0.6"), on_hand_at_generation: 1, packs_to_order: 1, order_quantity: 1)
    expect(lines["Frozen mixed vegetables"]).to eq(quantity_needed: BigDecimal("1.25"), on_hand_at_generation: 2, packs_to_order: 1, order_quantity: 2)
    expect(lines["Laundry detergent"]).to eq(quantity_needed: BigDecimal("0.5"), on_hand_at_generation: 1, packs_to_order: 1, order_quantity: 1)
    expect(lines["Paper towels"]).to eq(quantity_needed: 6, on_hand_at_generation: 8, packs_to_order: 1, order_quantity: 12)
    expect(lines).not_to have_key("Large eggs")
    expect(lines.keys).not_to include("Long-grain rice", "Canned black beans", "Cheddar cheese", "Whole wheat pasta")
  end

  it "orders oats too: 1.25 lb needed over on hand 3 and buffer 2, in one 5 lb pack" do
    scenario = maple_week

    described_class.new(scenario.shopping_list).generate

    expect(lines_by_name(scenario.shopping_list)["Rolled oats"]).to eq(quantity_needed: BigDecimal("1.25"), on_hand_at_generation: 3, packs_to_order: 1, order_quantity: 5)
  end

  it "ignores the Monday lunch served inside week W after generation (no history, so 1 alternative)" do
    scenario = maple_week
    create(:meal_service, planned_meal: scenario.planned_meals[:monday_lunch], served_by: scenario.owner,
      served_at: Time.zone.local(2026, 12, 7, 12, 5), diners_main: 4, diners_alternative: 3)
    generation = described_class.new(scenario.shopping_list)

    expect(generation.alternative_diners(scenario.planned_meals[:monday_lunch])).to eq(1)
    expect(generation.main_diners(scenario.planned_meals[:monday_lunch])).to eq(4)
  end

  it "averages the last four Monday lunches (1, 2, 0, 2) and rounds up to 2 alternative and 3 main" do
    scenario = maple_week
    serve(scenario, day: "monday", meal: "lunch", week_of: Date.new(2026, 11, 9), alternative: 1)
    serve(scenario, day: "monday", meal: "lunch", week_of: Date.new(2026, 11, 16), alternative: 2)
    serve(scenario, day: "monday", meal: "lunch", week_of: Date.new(2026, 11, 23), alternative: 0)
    serve(scenario, day: "monday", meal: "lunch", week_of: Date.new(2026, 11, 30), alternative: 2)
    generation = described_class.new(scenario.shopping_list)

    expect(generation.alternative_diners(scenario.planned_meals[:monday_lunch])).to eq(2)
    expect(generation.main_diners(scenario.planned_meals[:monday_lunch])).to eq(3)
    expect(generation.alternative_diners(scenario.planned_meals[:monday_dinner])).to eq(1)
  end

  it "averages only the weeks a slot was served" do
    scenario = maple_week
    serve(scenario, day: "monday", meal: "lunch", week_of: Date.new(2026, 11, 16), alternative: 2)
    serve(scenario, day: "monday", meal: "lunch", week_of: Date.new(2026, 11, 30), alternative: 3)

    expect(described_class.new(scenario.shopping_list).alternative_diners(scenario.planned_meals[:monday_lunch])).to eq(3)
  end

  it "leaves out services older than four weeks before generation and other homes' services" do
    scenario = maple_week
    serve(scenario, day: "monday", meal: "lunch", week_of: Date.new(2026, 11, 2), alternative: 4)
    other_menu = create(:weekly_menu, week_of: Date.new(2026, 11, 30))
    other_meal = create(:planned_meal, weekly_menu: other_menu, day: "monday", meal: "lunch")
    create(:meal_service, planned_meal: other_meal, served_at: Time.zone.local(2026, 11, 30, 12), diners_alternative: 5)

    expect(described_class.new(scenario.shopping_list).alternative_diners(scenario.planned_meals[:monday_lunch])).to eq(1)
  end

  it "scales the planned diners into each recipe's need" do
    scenario = maple_week
    serve(scenario, day: "monday", meal: "dinner", week_of: Date.new(2026, 11, 30), alternative: 2)

    described_class.new(scenario.shopping_list).generate

    # Monday dinner now plans 3 main: mild chili turkey 2 lb × 3/8 = 0.75.
    expect(lines_by_name(scenario.shopping_list)["Frozen ground turkey"]).to include(quantity_needed: BigDecimal("0.75"), packs_to_order: 2)
  end

  it "plans no main diners when the planned alternatives reach the census" do
    scenario = maple_week
    CensusEntry.where(home: scenario.home).delete_all
    create(:census_entry, home: scenario.home, recorded_by: scenario.owner, resident_count: 1, effective_on: Date.new(2026, 11, 1))
    generation = described_class.new(scenario.shopping_list)

    expect(generation.main_diners(scenario.planned_meals[:monday_dinner])).to eq(0)
    generation.generate
    # No main diners means no turkey from the menu; it is still restocked from on hand 1 to its buffer of 2.
    expect(lines_by_name(scenario.shopping_list)["Frozen ground turkey"]).to include(quantity_needed: 0)
  end

  it "uses the latest census on or before the week, not a later one" do
    scenario = maple_week
    create(:census_entry, home: scenario.home, recorded_by: scenario.owner, resident_count: 9, effective_on: Date.new(2026, 12, 8))
    create(:census_entry, home: scenario.home, recorded_by: scenario.owner, resident_count: 7, effective_on: Date.new(2026, 12, 7))

    expect(described_class.new(scenario.shopping_list).census.resident_count).to eq(7)
  end

  def unused_item_stock(scenario, on_hand:)
    soap = create(:supply_item, owner: scenario.owner, name: "Dish soap", unit: "bottle", storage_type: "household")
    create(:stock_level, home: scenario.home, supply_item: soap, on_hand:, buffer_quantity: 2, pack_size: 3)
  end

  it "restocks an item below its buffer even when this week's menu does not use it" do
    scenario = maple_week
    unused_item_stock(scenario, on_hand: 1) # no recipe uses it and it has no expected weekly usage

    described_class.new(scenario.shopping_list).generate

    expect(lines_by_name(scenario.shopping_list)["Dish soap"]).to eq(quantity_needed: 0, on_hand_at_generation: 1, packs_to_order: 1, order_quantity: 3)
  end

  it "leaves out an unused item sitting exactly at its buffer" do
    scenario = maple_week
    unused_item_stock(scenario, on_hand: 2)

    described_class.new(scenario.shopping_list).generate

    expect(lines_by_name(scenario.shopping_list)).not_to have_key("Dish soap")
  end

  it "uses on hand 0, buffer 0, and pack size 1 for an item with no stock level at the home" do
    scenario = maple_week
    scenario.stock[:turkey].destroy!

    described_class.new(scenario.shopping_list).generate

    expect(lines_by_name(scenario.shopping_list)["Frozen ground turkey"]).to eq(quantity_needed: 1, on_hand_at_generation: 0, packs_to_order: 1, order_quantity: 1)
  end

  it "replaces a draft's lines when regenerated" do
    scenario = maple_week
    stale = create(:shopping_list_line, shopping_list: scenario.shopping_list, supply_item: scenario.items[:eggs])
    described_class.new(scenario.shopping_list).generate
    scenario.stock[:milk].update!(on_hand: 5)

    described_class.new(scenario.shopping_list.reload).generate

    expect(ShoppingListLine.exists?(stale.id)).to be(false)
    lines = lines_by_name(scenario.shopping_list)
    expect(lines).not_to have_key("Whole milk")
    expect(lines.keys).to include("Frozen ground turkey", "Paper towels")
  end

  it "refuses an approved list and keeps its lines" do
    scenario = maple_week
    line = create(:shopping_list_line, shopping_list: scenario.shopping_list, supply_item: scenario.items[:eggs])
    scenario.shopping_list.approve!
    generation = described_class.new(scenario.shopping_list)

    expect(generation.generate).to be(false)
    expect(generation.errors.full_messages).to eq(["An approved shopping list cannot be regenerated."])
    expect(scenario.shopping_list.lines.reload).to eq([line])
  end

  it "refuses a week with no weekly menu" do
    scenario = maple_week
    other_week = create(:shopping_list, home: scenario.home, week_of: Date.new(2026, 12, 14))
    generation = described_class.new(other_week)

    expect(generation.generate).to be(false)
    expect(generation.errors.full_messages.to_sentence).to include("no weekly menu for the week of December 14, 2026")
    expect(other_week.lines.reload).to be_empty
  end

  it "refuses a home with no census on or before the week" do
    scenario = maple_week
    CensusEntry.where(home: scenario.home).delete_all
    generation = described_class.new(scenario.shopping_list)

    expect(generation.generate).to be(false)
    expect(generation.errors.full_messages.to_sentence).to include("no census on or before December 7, 2026")
  end
end
