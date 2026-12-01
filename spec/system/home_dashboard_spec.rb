require "rails_helper"

# Visits the dashboard, weekly menu grid, print view, and a refused diners step; each visit and click runs
# the accessibility audit.
RSpec.describe "Home dashboard and weekly menu", type: :system do
  around do |example|
    travel_to(Time.zone.local(2026, 12, 7, 9, 0)) { example.run }
  end

  it "shows the House Manager today's meals, waiting items, and the week's menu and print view" do
    scenario = maple_breakfast
    marcus = create(:membership, home: scenario.home, role: "house_manager", user: create(:user, name: "Marcus Lee")).user
    create(:menu_change_request, planned_meal: scenario.planned_meal, requested_by: marcus, reason: "Residents asked for pancakes.")
    create(:shopping_list, home: scenario.home, week_of: Date.new(2026, 12, 7))

    visit "/login"
    fill_in "email", with: marcus.email
    fill_in "password", with: "a sufficiently long password"
    find("form[action='/login']").find("[type=submit]").click
    expect(page).not_to have_current_path("/login", ignore_query: true)
    wait_for_turbo

    visit home_path(scenario.home)
    expect(page).to have_css("h2", text: "Today's meals")
    expect(page).to have_css("h2", text: "Waiting for approval")
    expect(page).to have_text("Shopping list for week of Dec 7")

    click_link "This week's menu"
    wait_for_turbo
    expect(page).to have_css("h3", text: "Monday, Dec 7")
    expect(page).to have_link("Request change")

    click_link "Print menu"
    wait_for_turbo
    expect(page).to have_css("h1", text: "Print: Maple House menu")
    expect(page).to have_css("td", text: "Overnight oats")

    visit new_planned_meal_meal_service_path(scenario.planned_meal)
    fill_in "Eating the main meal: Overnight oats", with: "0"
    fill_in "Eating the alternative: Veggie scrambled eggs", with: "0"
    click_button "Continue"
    wait_for_turbo
    expect(page).to have_text("Enter at least one diner")
    expect(MealService.count).to eq(0)
  end
end
