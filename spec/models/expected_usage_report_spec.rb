require "rails_helper"

RSpec.describe ExpectedUsageReport do
  around do |example|
    travel_to(Time.zone.local(2026, 12, 8, 10)) { example.run }
  end

  def rows_by_name(report)
    report.rows.index_by { |row| row.supply_item.name }
  end

  it "computes the notes' Maple week of Dec 7: served meals from entered diners, the rest from census and the default alternative" do
    scenario = maple_week_in_progress
    report = described_class.new(home: scenario.home, week_of: Date.new(2026, 12, 7))
    rows = rows_by_name(report)

    expect(rows["Long-grain rice"]).to have_attributes(expected: BigDecimal(1), actual: BigDecimal(1), difference: BigDecimal(0))
    expect(rows["Long-grain rice"].over?).to be(false)
    expect(rows["Laundry detergent"]).to have_attributes(expected: BigDecimal("0.5"), actual: BigDecimal(1), difference: BigDecimal("0.5"), percent_over: 100)
    expect(rows["Laundry detergent"].over?).to be(true)
    expect(rows["Whole milk"]).to have_attributes(expected: BigDecimal("0.6"), actual: BigDecimal("0.03"))
    expect(rows["Rolled oats"]).to have_attributes(expected: BigDecimal("1.25"), actual: BigDecimal(0))
    expect(rows["Canned black beans"]).to have_attributes(expected: BigDecimal("2.33"), actual: BigDecimal("1.33"))
    expect(rows["Paper towels"]).to have_attributes(expected: BigDecimal(6), actual: BigDecimal(0))
    expect(report.in_progress?).to be(true)
  end

  it "lists items by storage type, then name" do
    scenario = maple_week_in_progress
    names = described_class.new(home: scenario.home, week_of: Date.new(2026, 12, 7)).rows.map { |row| row.supply_item.name }

    expect(names.first(4)).to eq(["Canned black beans", "Long-grain rice", "Rolled oats", "Whole wheat pasta"])
    expect(names.last(2)).to eq(["Laundry detergent", "Paper towels"])
  end

  it "filters items by a case-insensitive partial name" do
    scenario = maple_week_in_progress
    report = described_class.new(home: scenario.home, week_of: Date.new(2026, 12, 7), query: " MILK ")

    expect(report.rows.map { |row| [row.supply_item.name, row.expected, row.actual] }).to eq([["Whole milk", BigDecimal("0.6"), BigDecimal("0.03")]])
    expect(described_class.new(home: scenario.home, week_of: Date.new(2026, 12, 7), query: "50%_").rows).to be_empty
  end

  it "flags an item with nothing expected but some used, and only more than 15% over" do
    expect(described_class::Row.new(supply_item: nil, expected: BigDecimal(0), actual: BigDecimal("0.5")).over?).to be(true)
    expect(described_class::Row.new(supply_item: nil, expected: BigDecimal(0), actual: BigDecimal(0)).over?).to be(false)
    expect(described_class::Row.new(supply_item: nil, expected: BigDecimal(1), actual: BigDecimal("1.15")).over?).to be(false)
    expect(described_class::Row.new(supply_item: nil, expected: BigDecimal(1), actual: BigDecimal("1.16")).over?).to be(true)
  end

  it "shows an item used that week that no meal or rule expected" do
    scenario = maple_week_in_progress
    waffles = create(:supply_item, owner: scenario.owner, name: "Frozen whole grain waffles", unit: "box", storage_type: "frozen")
    create(:stock_level, home: scenario.home, supply_item: waffles, on_hand: 3)
    create(:inventory_log, home: scenario.home, supply_item: waffles, kind: "used", quantity: 1, logged_on: Date.new(2026, 12, 9), logged_by: scenario.owner)

    row = rows_by_name(described_class.new(home: scenario.home, week_of: Date.new(2026, 12, 7)))["Frozen whole grain waffles"]
    expect(row).to have_attributes(expected: BigDecimal(0), actual: BigDecimal(1), percent_over: nil)
    expect(row.over?).to be(true)
  end

  it "counts only that week's used logs, by New York date" do
    scenario = maple_week_in_progress
    create(:inventory_log, home: scenario.home, supply_item: scenario.items[:detergent], kind: "used", quantity: BigDecimal("0.1"),
      logged_on: Date.new(2026, 12, 6), logged_by: scenario.owner, skip_on_hand_adjustment: true)
    create(:inventory_log, home: scenario.home, supply_item: scenario.items[:detergent], kind: "received", quantity: 2,
      logged_on: Date.new(2026, 12, 8), logged_by: scenario.owner)

    expect(rows_by_name(described_class.new(home: scenario.home, week_of: Date.new(2026, 12, 7)))["Laundry detergent"].actual).to eq(1)
  end

  it "uses the slot's alternative history from the 4 weeks before the week, as list generation does" do
    scenario = maple_week_in_progress
    earlier = create(:weekly_menu, home: scenario.home, week_of: Date.new(2026, 11, 30))
    earlier_breakfast = create(:planned_meal, weekly_menu: earlier, day: "tuesday", meal: "breakfast",
      main_recipe: scenario.recipes[:scramble], alternative_recipe: scenario.recipes[:oats])
    create(:meal_service, planned_meal: earlier_breakfast, served_at: Time.zone.local(2026, 12, 1, 8), diners_main: 2, diners_alternative: 3)

    # Tuesday breakfast now plans 3 alternative (oats) and 2 main: oats 1.5 × 4/6 (Monday) + 1.5 × 3/6 = 1.75.
    expect(rows_by_name(described_class.new(home: scenario.home, week_of: Date.new(2026, 12, 7)))["Rolled oats"].expected).to eq(BigDecimal("1.75"))
  end

  it "leaves unserved meals without an estimate when the home has no census on or before the week" do
    scenario = maple_week_in_progress
    scenario.home.census_entries.delete_all
    report = described_class.new(home: scenario.home, week_of: Date.new(2026, 12, 7))

    expect(rows_by_name(report)["Rolled oats"]).to be_nil
    expect(rows_by_name(report)["Long-grain rice"].expected).to eq(1)
    expect(report.unestimated_meals?).to be(true)
  end
end
