require "rails_helper"

RSpec.describe "Reports", type: :request do
  include ActionView::RecordIdentifier

  around do |example|
    travel_to(Time.zone.local(2026, 12, 8, 10)) { example.run }
  end

  def sign_in(user)
    reset!
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
  end

  def expected_rows(page)
    page.css("#expected-usage-table tbody tr").map { |row| row.css("th, td").map { |cell| cell.text.squish } }
  end

  it "shows the Owner November spend, usage, and purchases across their homes" do
    data = november_logs
    sign_in data[:owner]

    get reports_path(from: "2026-11-01", to: "2026-11-30")

    expect(response).to have_http_status(:ok)
    page = response.parsed_body
    expect(page.at_css(".page-description").text).to eq("Nov 1, 2026 – Nov 30, 2026 · All homes")
    expect(page.at_css("#report-spend-total").text).to eq("$13.92")
    expect(page.at_css("#spend-refrigerated").text.squish).to eq("Refrigerated $7.98")
    expect(page.at_css("#spend-pantry").text.squish).to eq("Pantry $5.94")
    usage = page.css("[aria-label='Usage by item'] li").map { |row| row.text.squish }
    expect(usage).to eq(["Dish soap Birch House · 1 bottle", "Frozen ground turkey Maple House · 2 lb", "Rolled oats Maple House · 1.5 lb"])
    expect(page.at_css("##{dom_id(data[:maple], :purchases)}").text.squish).to eq("Maple House 2 receipts · $13.92")
    expect(page.at_css("##{dom_id(data[:birch], :purchases)}").text.squish).to eq("Birch House No receipts")
  end

  it "defaults to this month so far and narrows to one home" do
    data = november_logs
    sign_in data[:owner]

    get reports_path
    expect(response.parsed_body.at_css("#report-spend-total").text).to eq("$3.99")

    get reports_path(home_id: data[:birch].id, from: "2026-11-01", to: "2026-11-30")
    page = response.parsed_body
    expect(page.at_css(".page-description").text).to eq("Nov 1, 2026 – Nov 30, 2026 · Birch House")
    expect(page.at_css("#report-spend-total").text).to eq("$0.00")
    expect(page.css("[aria-label='Usage by item'] li").map { |row| row.text.squish }).to eq(["Dish soap Birch House · 1 bottle"])
  end

  it "shows staff only the homes they belong to" do
    data = november_logs
    caregiver = create(:membership, home: data[:birch], role: "caregiver").user
    sign_in caregiver

    get reports_path(from: "2026-11-01", to: "2026-11-30")
    page = response.parsed_body
    expect(page.at_css("#report-spend-total").text).to eq("$0.00")
    expect(page.text).not_to include("Maple House")
    expect(page.css("[aria-label='Usage by item'] li").map { |row| row.text.squish }).to eq(["Dish soap Birch House · 1 bottle"])

    get reports_path(home_id: data[:maple].id)
    expect(response).to have_http_status(:not_found)
  end

  it "shows expected vs actual usage for the week with the detergent highlighted" do
    scenario = maple_week_in_progress
    sign_in scenario.owner

    get reports_path(home_id: scenario.home.id, week: "2026-12-07")

    page = response.parsed_body
    expect(page.at_css("#week option[selected]").text).to eq("Week of Dec 7, 2026 (this week)")
    rows = expected_rows(page)
    expect(rows).to include(["Long-grain rice", "Pantry", "1 lb", "1", "0"])
    expect(rows).to include(["Laundry detergent", "Household supplies", "0.5 bottle", "1", "+0.5 (100% over)"])
    expect(rows).to include(["Whole milk", "Refrigerated", "0.6 gallon", "0.03", "-0.57"])
    detergent = page.at_css("##{dom_id(scenario.items[:detergent], :expected)}")
    expect(detergent["class"]).to include("ledger-flag")
    expect(detergent.at_css(".badge-alert")).to be_present
    expect(page.at_css("##{dom_id(scenario.items[:rice], :expected)}")["class"].to_s).not_to include("ledger-flag")
  end

  it "searching milk shows only Whole milk, and another week shows that week" do
    scenario = maple_week_in_progress
    sign_in scenario.owner

    get reports_path(home_id: scenario.home.id, week: "2026-12-07", q: "milk")
    expect(expected_rows(response.parsed_body)).to eq([["Whole milk", "Refrigerated", "0.6 gallon", "0.03", "-0.57"]])
    expect(response.parsed_body.at_css("#q")["value"]).to eq("milk")

    get reports_path(home_id: scenario.home.id, week: "2026-11-30")
    expect(response.parsed_body.at_css("#expected-usage-scope").text.squish).to eq("Maple House, week of Nov 30, 2026.")
    expect(expected_rows(response.parsed_body).map(&:first)).to eq(["Laundry detergent", "Paper towels"])
  end

  it "uses the first home for expected usage when all homes are shown, and ignores a malformed week" do
    scenario = maple_week_in_progress
    sign_in scenario.owner

    get reports_path(week: "not-a-date")

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.at_css("#expected-usage-scope").text.squish).to eq("Maple House, week of Dec 7, 2026.")
  end

  it "says so when the person belongs to no home" do
    sign_in create(:user)
    get reports_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include("You are not on the staff of any home yet.")
  end

  it "sends a guest to sign in" do
    get reports_path
    expect(response).to redirect_to("/login")
  end
end
