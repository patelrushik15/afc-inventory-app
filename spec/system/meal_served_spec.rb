require "rails_helper"

RSpec.describe "Meal Served", type: :system do
  around do |example|
    travel_to(Time.zone.local(2026, 12, 7, 8, 30)) { example.run }
  end

  def sign_in(account)
    visit "/login"
    fill_in "email", with: account.email
    fill_in "password", with: "a sufficiently long password"
    find("form[action='/login']").find("[type=submit]").click
    expect(page).not_to have_current_path("/login", ignore_query: true)
    wait_for_turbo
  end

  it "marks today's breakfast served from the dashboard and logs its usage" do
    scenario = maple_breakfast
    carlos = create(:membership, home: scenario.home, role: "caregiver", user: create(:user, name: "Carlos Rivera")).user
    sign_in carlos

    visit home_path(scenario.home)
    within("[aria-labelledby='todays-meals-heading']") do
      click_link "Meal Served"
    end
    wait_for_turbo

    expect(page).to have_css("h1", text: "Who ate breakfast?")
    expect(page).to have_field("Eating the main meal: Overnight oats", with: "5")
    fill_in "Eating the main meal: Overnight oats", with: "4"
    fill_in "Eating the alternative: Veggie scrambled eggs", with: "1"
    click_button "Continue"
    wait_for_turbo

    expect(page).to have_css("h1", text: "Breakfast served to 4 (main) + 1 (alternative)?")
    click_link "Yes, it was served"
    wait_for_turbo

    expect(page).to have_css("h1", text: "Breakfast served")
    expect(find(".usage-rows li", text: "Rolled oats").text.squish).to eq("Rolled oats 1 lb")
    click_button "Log Usage"
    wait_for_turbo

    expect(page).to have_current_path(home_path(scenario.home))
    expect(page).to have_text("Served ✓ 8:30 AM by Carlos Rivera")
    expect(scenario.planned_meal.reload.meal_service.usage_logs.count).to eq(5)
    expect(scenario.stock[:oats].reload.on_hand).to eq(2)
  end

  it "edits the usage rows before logging them" do
    scenario = maple_breakfast
    sign_in scenario.owner

    visit options_planned_meal_meal_service_path(scenario.planned_meal, meal_serving: {diners_main: 4, diners_alternative: 1})
    click_link "Edit"
    wait_for_turbo

    fill_in "Quantity of Rolled oats", with: "1.5"
    click_button "Remove Cheddar cheese"
    wait_for_turbo
    expect(page).to have_no_field("Quantity of Cheddar cheese")
    expect(page).to have_field("Quantity of Rolled oats", with: "1.5")

    select "Frozen whole grain waffles", from: "Supply item to add"
    fill_in "Quantity to add", with: "1"
    click_button "Add"
    wait_for_turbo
    expect(page).to have_field("Quantity of Frozen whole grain waffles", with: "1")

    within(".form-actions") { click_button "Log usage" }
    wait_for_turbo

    expect(page).to have_current_path(home_path(scenario.home))
    logs = scenario.planned_meal.reload.meal_service.usage_logs.preload(:supply_item)
    expect(logs.to_h { |log| [log.supply_item.name, log.quantity] }).to eq(
      "Rolled oats" => BigDecimal("1.5"), "Whole milk" => BigDecimal("0.33"), "Large eggs" => BigDecimal("0.17"),
      "Frozen mixed vegetables" => BigDecimal("0.08"), "Frozen whole grain waffles" => BigDecimal(1)
    )
  end
end
