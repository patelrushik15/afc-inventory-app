require "rails_helper"

RSpec.describe "Reports, ordering rules, and staff", type: :system do
  around do |example|
    travel_to(Time.zone.local(2026, 12, 8, 10)) { example.run }
  end

  def sign_in(account)
    visit "/login"
    fill_in "email", with: account.email
    fill_in "password", with: "a sufficiently long password"
    find("form[action='/login']").find("[type=submit]").click
    expect(page).not_to have_current_path("/login", ignore_query: true)
    wait_for_turbo
  end

  it "the Owner reads the week's expected vs actual usage and searches for milk" do
    scenario = maple_week_in_progress
    sign_in scenario.owner

    visit home_path(scenario.home)
    within(".home-sections") { click_link "Reports" }
    wait_for_turbo

    expect(page).to have_css("h1", text: "Reports")
    within("#expected-usage-table") do
      expect(find("tr", text: "Laundry detergent")).to have_css(".badge-alert", text: "+0.5 (100% over)")
    end
    fill_in "Search items", with: "milk"
    within("form:has(#q)") { click_button "Show" }
    wait_for_turbo

    expect(page).to have_css("#expected-usage-table tbody tr", count: 1)
    expect(find("#expected-usage-table tbody tr").text.squish).to eq("Whole milk Refrigerated 0.6 gallon 0.03 -0.57")
  end

  it "the Owner edits a home's ordering rules in one table" do
    scenario = maple_week
    sign_in scenario.owner

    visit home_ordering_rules_path(scenario.home)
    turkey_buffer = "stock_levels_#{scenario.stock[:turkey].id}_buffer_quantity"
    expect(find_field(turkey_buffer)["aria-label"]).to eq("Buffer stock for Frozen ground turkey")
    fill_in turkey_buffer, with: "3"
    fill_in "stock_levels_#{scenario.stock[:milk].id}_expected_weekly_usage", with: "1"
    click_button "Save rules"
    wait_for_turbo

    expect(page).to have_text("Ordering rules saved.")
    expect(page).to have_field(turkey_buffer, with: "3")
    expect(scenario.stock[:milk].reload.expected_weekly_usage).to eq(1)
  end

  it "the Owner adds staff by email and switches homes from the header" do
    owner = create(:user, name: "Dana Okafor")
    maple = create(:home, owner:, name: "Maple House")
    create(:home, owner:, name: "Birch House")
    create(:user, name: "Ana Diaz", email: "ana@example.com")
    sign_in owner

    visit home_memberships_path(maple)
    expect(page).to have_css("h1", text: "Staff · Maple House")
    fill_in "Staff member's email", with: "ana@example.com"
    select "Cook", from: "Role"
    click_button "Add to Maple House"
    wait_for_turbo

    expect(find("[aria-label='Staff']")).to have_text("Ana Diaz")
    expect(Membership.find_by!(home: maple, user: User.find_by!(email: "ana@example.com")).role).to eq("cook")

    find("a[data-home-switch]", text: "Birch House", match: :first).click
    wait_for_turbo
    expect(page).to have_css("h1", text: "Birch House")
  end
end
