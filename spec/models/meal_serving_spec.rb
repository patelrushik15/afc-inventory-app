require "rails_helper"

RSpec.describe MealServing do
  # The scenario's meal is Monday, Dec 7, 2026; Meal Served takes only today's meals (America/New_York).
  around do |example|
    travel_to(Time.zone.local(2026, 12, 7, 7, 0)) { example.run }
  end

  def serving(scenario, main, alternative, served_by: scenario.owner)
    described_class.new(planned_meal: scenario.planned_meal, served_by:, diners_main: main, diners_alternative: alternative)
  end

  def quantities(rows)
    rows.to_h { |row| [row.supply_item.name, row.quantity] }
  end

  it "scales each recipe by its own diners and servings, rounded to 2 decimals" do
    scenario = maple_breakfast

    expect(quantities(serving(scenario, 3, 2).scaled_rows)).to eq(
      "Rolled oats" => BigDecimal("0.75"), "Whole milk" => BigDecimal("0.25"), "Large eggs" => BigDecimal("0.33"),
      "Frozen mixed vegetables" => BigDecimal("0.17"), "Cheddar cheese" => BigDecimal("0.08")
    )
  end

  it "sums an item that both recipes use into one row" do
    scenario = maple_breakfast
    create(:recipe_ingredient, recipe: scenario.planned_meal.alternative_recipe, supply_item: scenario.items[:milk], quantity: BigDecimal("0.6"))

    expect(quantities(serving(scenario, 3, 2).scaled_rows)["Whole milk"]).to eq(BigDecimal("0.45"))
  end

  it "leaves out a recipe nobody ate" do
    scenario = maple_breakfast

    expect(quantities(serving(scenario, 5, 0).scaled_rows).keys).to eq(["Rolled oats", "Whole milk"])
  end

  it "requires both counts as whole numbers of at least 0" do
    scenario = maple_breakfast

    blank = serving(scenario, "", nil)
    expect(blank).not_to be_valid
    expect(blank.errors.of_kind?(:diners_main, :blank)).to be(true)
    expect(blank.errors.of_kind?(:diners_alternative, :blank)).to be(true)

    negative = serving(scenario, "-1", "1.5")
    expect(negative).not_to be_valid
    expect(negative.errors.of_kind?(:diners_main, :greater_than_or_equal_to)).to be(true)
    expect(negative.errors.of_kind?(:diners_alternative, :not_an_integer)).to be(true)

    expect(serving(scenario, "0", "1")).to be_valid
  end

  it "refuses 0 + 0 with Enter at least one diner" do
    scenario = maple_breakfast

    nobody = serving(scenario, "0", "0")

    expect(nobody).not_to be_valid
    expect(nobody.errors.full_messages).to eq(["Enter at least one diner"])
  end

  it "logs one Used entry per scaled item tied to a new meal service, and lowers on hand" do
    scenario = maple_breakfast
    carlos = create(:membership, home: scenario.home, role: "caregiver", user: create(:user, name: "Carlos Rivera")).user
    meal_serving = serving(scenario, "4", "1", served_by: carlos)

    travel_to Time.zone.local(2026, 12, 7, 8, 30)
    expect(meal_serving.log(meal_serving.scaled_rows)).to be(true)

    meal_service = scenario.planned_meal.reload.meal_service
    expect(meal_service).to have_attributes(served_by: carlos, diners_main: 4, diners_alternative: 1,
      served_at: Time.zone.local(2026, 12, 7, 8, 30))
    logs = meal_service.usage_logs.preload(:supply_item)
    expect(logs.to_h { |log| [log.supply_item.name, log.quantity] }).to eq(
      "Rolled oats" => BigDecimal(1), "Whole milk" => BigDecimal("0.33"), "Large eggs" => BigDecimal("0.17"),
      "Frozen mixed vegetables" => BigDecimal("0.08"), "Cheddar cheese" => BigDecimal("0.04")
    )
    expect(logs).to all(have_attributes(kind: "used", home_id: scenario.home.id, logged_by_id: carlos.id,
      logged_on: Date.new(2026, 12, 7), note: "Monday breakfast served"))
    expect(scenario.stock[:oats].reload.on_hand).to eq(2)
    expect(scenario.stock[:milk].reload.on_hand).to eq(BigDecimal("0.67"))
  end

  it "refuses the whole meal when any amount is more than on hand" do
    scenario = maple_breakfast(on_hand: {cheddar: BigDecimal("0.01")})
    meal_serving = serving(scenario, "4", "1")

    expect {
      expect(meal_serving.log(meal_serving.scaled_rows)).to be(false)
    }.to not_change(MealService, :count).and not_change(InventoryLog, :count)

    expect(meal_serving.refused_logs.map { |log| log.supply_item.name }).to eq(["Cheddar cheese"])
    expect(meal_serving.refused_logs.first.errors.of_kind?(:quantity, :more_than_on_hand)).to be(true)
    expect(scenario.stock[:oats].reload.on_hand).to eq(3)
  end

  it "counts an item with no stock level at the home as 0 on hand" do
    scenario = maple_breakfast
    scenario.stock[:cheddar].destroy!
    meal_serving = serving(scenario, "4", "1")

    expect(meal_serving.log(meal_serving.scaled_rows)).to be(false)
    expect(meal_serving.refused_logs.map { |log| log.supply_item.name }).to eq(["Cheddar cheese"])
    expect(MealService.count).to eq(0)
  end

  it "logs exactly the rows given" do
    scenario = maple_breakfast
    meal_serving = serving(scenario, "4", "1")
    row = Struct.new(:supply_item, :quantity)
    rows = meal_serving.scaled_rows.reject { |scaled| scaled.supply_item == scenario.items[:cheddar] }
      .map { |scaled| row.new(scaled.supply_item, (scaled.supply_item == scenario.items[:oats]) ? "1.5" : scaled.quantity) }
    rows << row.new(scenario.items[:waffles], "1")

    expect(meal_serving.log(rows)).to be(true)

    logs = scenario.planned_meal.reload.meal_service.usage_logs.preload(:supply_item)
    expect(logs.to_h { |log| [log.supply_item.name, log.quantity] }).to eq(
      "Rolled oats" => BigDecimal("1.5"), "Whole milk" => BigDecimal("0.33"), "Large eggs" => BigDecimal("0.17"),
      "Frozen mixed vegetables" => BigDecimal("0.08"), "Frozen whole grain waffles" => BigDecimal(1)
    )
    expect(scenario.stock[:cheddar].reload.on_hand).to eq(1)
    expect(scenario.stock[:waffles].reload.on_hand).to eq(3)
  end

  it "serves a meal once" do
    scenario = maple_breakfast
    first = serving(scenario, "4", "1")
    expect(first.log(first.scaled_rows)).to be(true)

    second = serving(scenario, "5", "0")
    expect {
      expect(second.log(second.scaled_rows)).to be(false)
    }.to not_change(InventoryLog, :count)
    expect(second.errors.of_kind?(:base, :already_served)).to be(true)
  end

  describe "today only (America/New_York)" do
    it "refuses a meal on another day without saving anything" do
      scenario = maple_breakfast(day: "tuesday")
      meal_serving = serving(scenario, "4", "1")

      expect {
        expect(meal_serving.log(meal_serving.scaled_rows)).to be(false)
      }.to not_change(MealService, :count).and not_change(InventoryLog, :count)
      expect(meal_serving.errors.full_messages).to eq(["Meal Served is only for today's meals."])
      expect(scenario.stock[:oats].reload.on_hand).to eq(3)
    end

    it "treats 11:30 PM Monday in New York (04:30 UTC Tuesday) as Monday, and stamps that day on the logs" do
      scenario = maple_breakfast
      meal_serving = serving(scenario, "4", "1")

      travel_to(Time.utc(2026, 12, 8, 4, 30))
      expect(meal_serving.log(meal_serving.scaled_rows)).to be(true)

      meal_service = scenario.planned_meal.reload.meal_service
      expect(meal_service.served_at.in_time_zone.to_date).to eq(Date.new(2026, 12, 7))
      expect(meal_service.usage_logs.pluck(:logged_on).uniq).to eq([Date.new(2026, 12, 7)])
    end

    it "refuses Monday's meal once it is past midnight in New York" do
      scenario = maple_breakfast
      meal_serving = serving(scenario, "4", "1")

      travel_to(Time.zone.local(2026, 12, 8, 0, 5))
      expect(meal_serving.log(meal_serving.scaled_rows)).to be(false)
      expect(meal_serving.errors.of_kind?(:base, :not_today)).to be(true)
    end
  end
end
