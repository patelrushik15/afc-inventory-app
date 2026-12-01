require "rails_helper"

RSpec.describe "Planned meal Meal Served flow", type: :request do
  include ActionView::RecordIdentifier

  around do |example|
    travel_to(Time.zone.local(2026, 12, 7, 8, 30)) { example.run }
  end

  def sign_in(user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
  end

  def caregiver_of(home, name: "Carlos Rivera")
    create(:membership, home:, role: "caregiver", user: create(:user, name:)).user
  end

  def counts(main, alternative)
    {meal_serving: {diners_main: main, diners_alternative: alternative}}
  end

  def logged_quantities(planned_meal)
    planned_meal.reload.meal_service.usage_logs.preload(:supply_item).to_h { |log| [log.supply_item.name, log.quantity] }
  end

  it "new prefills main with the latest census on or before today and leaves the alternative blank" do
    scenario = maple_breakfast
    create(:census_entry, home: scenario.home, recorded_by: scenario.owner, resident_count: 9, effective_on: Date.new(2026, 12, 8))
    sign_in caregiver_of(scenario.home)

    get new_planned_meal_meal_service_path(scenario.planned_meal)

    expect(response).to have_http_status(:ok)
    form = response.parsed_body
    expect(form.at_css("input[name='meal_serving[diners_main]']")["value"]).to eq("5")
    expect(form.at_css("input[name='meal_serving[diners_alternative]']")["value"]).to be_nil
    expect(form.text).to include("Eating the main meal: Overnight oats", "Eating the alternative: Veggie scrambled eggs", "Census: 5 residents")
  end

  it "new sends a guest to sign in" do
    scenario = maple_breakfast
    get new_planned_meal_meal_service_path(scenario.planned_meal)
    expect(response).to redirect_to("/login")
  end

  it "refuses every step to someone who is not staff of the home" do
    scenario = maple_breakfast
    sign_in create(:user)

    get new_planned_meal_meal_service_path(scenario.planned_meal)
    expect(response).to have_http_status(:not_found)
    expect {
      post planned_meal_meal_service_path(scenario.planned_meal), params: counts(4, 1)
    }.not_to change(MealService, :count)
    expect(response).to have_http_status(:not_found)
  end

  it "keeps blank or negative counts on the diners screen with an error on that field" do
    scenario = maple_breakfast
    sign_in caregiver_of(scenario.home)

    post confirm_planned_meal_meal_service_path(scenario.planned_meal), params: counts("-1", "")

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body.at_css("#meal_serving_diners_main_errors").text).to include("must be greater than or equal to 0")
    expect(response.parsed_body.at_css("#meal_serving_diners_alternative_errors").text).to include("can't be blank")
    expect(response.parsed_body.at_css("input[name='meal_serving[diners_main]']")["aria-invalid"]).to eq("true")
  end

  it "refuses 0 + 0 with Enter at least one diner" do
    scenario = maple_breakfast
    sign_in caregiver_of(scenario.home)

    post confirm_planned_meal_meal_service_path(scenario.planned_meal), params: counts("0", "0")

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body.text).to include("Enter at least one diner")
  end

  it "continues to a confirmation that restates the counts, then to the scaled usage" do
    scenario = maple_breakfast
    sign_in caregiver_of(scenario.home)

    post confirm_planned_meal_meal_service_path(scenario.planned_meal), params: counts("4", "1")
    expect(response).to redirect_to(confirm_planned_meal_meal_service_path(scenario.planned_meal, counts("4", "1")))

    follow_redirect!
    expect(response.parsed_body.at_css("h1").text).to eq("Breakfast served to 4 (main) + 1 (alternative)?")

    get options_planned_meal_meal_service_path(scenario.planned_meal, counts("4", "1"))
    rows = response.parsed_body.css(".usage-rows li").map { |row| row.text.squish }
    expect(rows).to eq(["Rolled oats 1 lb", "Whole milk 0.33 gallon", "Large eggs 0.17 dozen", "Frozen mixed vegetables 0.08 lb", "Cheddar cheese 0.04 lb"])
    expect(MealService.count).to eq(0)
  end

  it "Log Usage marks the meal served, logs each scaled item, lowers on hand, and returns to the dashboard" do
    scenario = maple_breakfast
    carlos = caregiver_of(scenario.home)
    sign_in carlos

    expect {
      post planned_meal_meal_service_path(scenario.planned_meal), params: counts("4", "1")
    }.to change(MealService, :count).by(1).and change(InventoryLog, :count).by(5)

    expect(response).to redirect_to(home_path(scenario.home))
    expect(logged_quantities(scenario.planned_meal)).to eq(
      "Rolled oats" => BigDecimal(1), "Whole milk" => BigDecimal("0.33"), "Large eggs" => BigDecimal("0.17"),
      "Frozen mixed vegetables" => BigDecimal("0.08"), "Cheddar cheese" => BigDecimal("0.04")
    )
    expect(scenario.planned_meal.meal_service).to have_attributes(served_by: carlos, diners_main: 4, diners_alternative: 1)
    expect(scenario.stock[:oats].reload.on_hand).to eq(2)

    follow_redirect!
    meal_row = response.parsed_body.at_css("##{dom_id(scenario.planned_meal, :today)}")
    expect(meal_row.text.squish).to include("Served ✓ 8:30 AM by Carlos Rivera")
    expect(meal_row.css("a").map(&:text)).not_to include("Meal Served")
  end

  it "refuses the whole meal when an amount is more than on hand and suggests Edit" do
    scenario = maple_breakfast(on_hand: {oats: BigDecimal("0.5")})
    sign_in caregiver_of(scenario.home)

    expect {
      post planned_meal_meal_service_path(scenario.planned_meal), params: counts("4", "1")
    }.to not_change(MealService, :count).and not_change(InventoryLog, :count)

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body.at_css(".alert[role=alert]").text.squish)
      .to eq("Nothing was logged: Rolled oats is more than the 0.5 on hand. Use Edit to change the quantities.")
    expect(scenario.stock[:milk].reload.on_hand).to eq(1)
  end

  it "Edit lists the scaled rows with quantity inputs and an Add ingredient choice from the owner's catalog" do
    scenario = maple_breakfast
    create(:supply_item, name: "Another owner's rice")
    sign_in caregiver_of(scenario.home)

    get usage_planned_meal_meal_service_path(scenario.planned_meal, counts("4", "1"))

    expect(response).to have_http_status(:ok)
    quantities = response.parsed_body.css("input[name$='[quantity]'][name^='meal_serving[rows]']").pluck("value")
    expect(quantities).to eq(["1", "0.33", "0.17", "0.08", "0.04"])
    options = response.parsed_body.css("select[name='meal_serving[add_supply_item_id]'] option").map(&:text)
    expect(options).to include("Frozen whole grain waffles")
    expect(options).not_to include("Another owner's rice")
  end

  it "Edit's Remove and Add revise the rows without saving anything" do
    scenario = maple_breakfast
    sign_in caregiver_of(scenario.home)
    rows = [{supply_item_id: scenario.items[:oats].id, quantity: "1"}, {supply_item_id: scenario.items[:cheddar].id, quantity: "0.04"}]

    expect {
      post usage_planned_meal_meal_service_path(scenario.planned_meal),
        params: {remove: "1", meal_serving: {diners_main: "4", diners_alternative: "1", edited: "1", rows:}}
    }.not_to change(InventoryLog, :count)
    follow_redirect!
    expect(response.parsed_body.css(".usage-rows li").map { |row| row.text.squish }).to match([a_string_including("Rolled oats")])

    post usage_planned_meal_meal_service_path(scenario.planned_meal),
      params: {add: "1", meal_serving: {diners_main: "4", diners_alternative: "1", edited: "1", rows: rows.first(1),
                                        add_supply_item_id: scenario.items[:waffles].id, add_quantity: "1"}}
    follow_redirect!
    names = response.parsed_body.css(".usage-rows li .font-medium").map(&:text)
    expect(names).to eq(["Rolled oats", "Frozen whole grain waffles"])
    expect(MealService.count).to eq(0)
  end

  it "Edit's Log usage logs exactly the rows shown" do
    scenario = maple_breakfast
    sign_in caregiver_of(scenario.home)
    rows = {
      "0" => {supply_item_id: scenario.items[:oats].id, quantity: "1.5"},
      "1" => {supply_item_id: scenario.items[:milk].id, quantity: "0.33"},
      "2" => {supply_item_id: scenario.items[:eggs].id, quantity: "0.17"},
      "3" => {supply_item_id: scenario.items[:vegetables].id, quantity: "0.08"},
      "4" => {supply_item_id: scenario.items[:waffles].id, quantity: "1"}
    }

    post planned_meal_meal_service_path(scenario.planned_meal),
      params: {meal_serving: {diners_main: "4", diners_alternative: "1", edited: "1", rows:}}

    expect(response).to redirect_to(home_path(scenario.home))
    expect(logged_quantities(scenario.planned_meal)).to eq(
      "Rolled oats" => BigDecimal("1.5"), "Whole milk" => BigDecimal("0.33"), "Large eggs" => BigDecimal("0.17"),
      "Frozen mixed vegetables" => BigDecimal("0.08"), "Frozen whole grain waffles" => BigDecimal(1)
    )
    expect(scenario.stock[:cheddar].reload.on_hand).to eq(1)
  end

  it "Edit shows a quantity larger than on hand on its row and saves nothing" do
    scenario = maple_breakfast
    sign_in caregiver_of(scenario.home)
    rows = {
      "0" => {supply_item_id: scenario.items[:oats].id, quantity: "1"},
      "1" => {supply_item_id: scenario.items[:milk].id, quantity: "5"}
    }

    expect {
      post planned_meal_meal_service_path(scenario.planned_meal),
        params: {meal_serving: {diners_main: "4", diners_alternative: "1", edited: "1", rows:}}
    }.to not_change(MealService, :count).and not_change(InventoryLog, :count)

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body.at_css("#meal_serving_rows_1_quantity_errors").text).to include("Whole milk: Quantity is more than the 1 on hand")
    expect(response.parsed_body.at_css("#meal_serving_rows_1_quantity")["aria-invalid"]).to eq("true")
    expect(response.parsed_body.at_css("#meal_serving_rows_0_quantity_errors")).to be_nil
    expect(scenario.stock[:oats].reload.on_hand).to eq(3)
  end

  it "refuses an Edit row naming an item outside the owner's catalog" do
    scenario = maple_breakfast
    sign_in caregiver_of(scenario.home)
    rows = {"0" => {supply_item_id: create(:supply_item).id, quantity: "1"}}

    expect {
      post planned_meal_meal_service_path(scenario.planned_meal),
        params: {meal_serving: {diners_main: "4", diners_alternative: "1", edited: "1", rows:}}
    }.not_to change(MealService, :count)
    expect(response).to have_http_status(:not_found)
  end

  it "refuses a second Meal Served on the same meal" do
    scenario = maple_breakfast
    sign_in caregiver_of(scenario.home)
    post planned_meal_meal_service_path(scenario.planned_meal), params: counts("4", "1")

    expect {
      post planned_meal_meal_service_path(scenario.planned_meal), params: counts("5", "0")
    }.to not_change(MealService, :count).and not_change(InventoryLog, :count)
    expect(response).to redirect_to(home_path(scenario.home))
    expect(flash[:alert]).to eq("Monday breakfast was already marked served.")

    get new_planned_meal_meal_service_path(scenario.planned_meal)
    expect(response).to redirect_to(home_path(scenario.home))
  end

  describe "today only (America/New_York)" do
    it "refuses every step for a meal on another day with a clear message" do
      scenario = maple_breakfast(day: "tuesday")
      sign_in caregiver_of(scenario.home)
      meal = scenario.planned_meal
      message = "Meal Served is only for today's meals. Tuesday breakfast is on December 8, 2026."

      [
        -> { get new_planned_meal_meal_service_path(meal) },
        -> { post confirm_planned_meal_meal_service_path(meal), params: counts("4", "1") },
        -> { get confirm_planned_meal_meal_service_path(meal, **counts("4", "1")) },
        -> { get options_planned_meal_meal_service_path(meal, **counts("4", "1")) },
        -> { get usage_planned_meal_meal_service_path(meal, **counts("4", "1")) },
        -> { post usage_planned_meal_meal_service_path(meal), params: counts("4", "1") },
        -> { post planned_meal_meal_service_path(meal), params: counts("4", "1") }
      ].each do |step|
        expect { step.call }.to not_change(MealService, :count).and not_change(InventoryLog, :count)
        expect(response).to redirect_to(home_path(scenario.home))
        expect(flash[:alert]).to eq(message)
      end
      expect(scenario.stock[:oats].reload.on_hand).to eq(3)
    end

    it "accepts Monday's meal at 11:50 PM Monday in New York, when it is already Tuesday in UTC" do
      scenario = maple_breakfast
      sign_in caregiver_of(scenario.home)
      travel_to(Time.utc(2026, 12, 8, 4, 50))

      post planned_meal_meal_service_path(scenario.planned_meal), params: counts("4", "1")

      expect(response).to redirect_to(home_path(scenario.home))
      expect(flash[:success]).to be_present
      expect(scenario.planned_meal.reload.meal_service.usage_logs.pluck(:logged_on).uniq).to eq([Date.new(2026, 12, 7)])
    end

    it "refuses yesterday's meal just after midnight in New York" do
      scenario = maple_breakfast
      sign_in caregiver_of(scenario.home)
      travel_to(Time.zone.local(2026, 12, 8, 0, 1))

      expect {
        post planned_meal_meal_service_path(scenario.planned_meal), params: counts("4", "1")
      }.not_to change(MealService, :count)
      expect(flash[:alert]).to eq("Meal Served is only for today's meals. Monday breakfast is on December 7, 2026.")
    end
  end
end
