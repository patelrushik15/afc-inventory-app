require "rails_helper"

RSpec.describe "Home census", type: :request do
  it "new prevents a guest from accessing protected records" do
    parent_record = create(:home)
    get new_home_census_entry_path(parent_record)
    expect(response).to redirect_to("/login")
  end

  it "create prevents a guest from accessing protected records" do
    parent_record = create(:home)
    submitted_values = {effective_on: Date.new(2000, 1, 1, Date::GREGORIAN), resident_count: 1}
    expect {
      post home_census_entries_path(parent_record), params: {census_entry: submitted_values}
    }.not_to change(CensusEntry, :count)
    expect(response).to redirect_to("/login")
  end

  def sign_in(user)
    reset!
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
  end

  def maple_census
    owner = create(:user, name: "Dana Okafor")
    home = create(:home, owner:, name: "Maple House")
    marcus = create(:membership, home:, role: "house_manager", user: create(:user, name: "Marcus Lee")).user
    carlos = create(:membership, home:, role: "caregiver", user: create(:user, name: "Carlos Rivera")).user
    entry = create(:census_entry, home:, recorded_by: marcus, resident_count: 5, effective_on: Date.new(2026, 11, 1))
    {owner:, home:, marcus:, carlos:, entry:}
  end

  it "index lists accessible records with the Update form for the House Manager" do
    data = maple_census
    other = create(:census_entry, resident_count: 9)
    sign_in data[:marcus]

    get home_census_entries_path(data[:home])

    expect(response).to have_http_status(:ok)
    page = response.parsed_body
    expect(page.at_css("h1").text).to eq("Census · Maple House")
    expect(page.css("[aria-label='History'] li").map { |row| row.text.squish }).to eq(["5 residents Since Nov 1, 2026 · Marcus Lee"])
    expect(page.at_css("#census-form-heading").text).to eq("Update Maple House census")
    expect(page.css("[aria-label='History'] li").pluck("id")).not_to include(a_string_ending_with(other.id))
    get home_path(data[:home])
    expect(response.parsed_body.text).to include("5 residents")
  end

  it "index shows a Caregiver the history without the Update form" do
    data = maple_census
    sign_in data[:carlos]
    get home_census_entries_path(data[:home])
    expect(response.parsed_body.css("[aria-label='History'] li").size).to eq(1)
    expect(response.parsed_body.at_css("#census-form-heading")).to be_nil
  end

  it "new accepts a permitted new-record request" do
    data = maple_census
    sign_in data[:marcus]
    get new_home_census_entry_path(data[:home])
    expect(response).to have_http_status(:ok)
  end

  it "new prevents another account from accessing protected records" do
    data = maple_census
    sign_in create(:user)
    get new_home_census_entry_path(data[:home])
    expect(response).to have_http_status(:not_found)
    sign_in data[:carlos]
    get new_home_census_entry_path(data[:home])
    expect(response).to have_http_status(:forbidden)
  end

  it "create persists the submitted values" do
    data = maple_census
    sign_in data[:marcus]
    expect {
      post home_census_entries_path(data[:home]), params: {census_entry: {effective_on: "2026-12-07", resident_count: "6"}}
    }.to change(CensusEntry, :count).by(1)
    expect(response).to redirect_to(home_census_entries_path(data[:home]))
    expect(CensusEntry.order(:created_at).last).to have_attributes(home: data[:home], recorded_by: data[:marcus], effective_on: Date.new(2026, 12, 7), resident_count: 6)
  end

  it "create prevents another account from accessing protected records" do
    data = maple_census
    sign_in data[:carlos]
    expect {
      post home_census_entries_path(data[:home]), params: {census_entry: {effective_on: "2026-12-07", resident_count: "6"}}
    }.not_to change(CensusEntry, :count)
    expect(response).to have_http_status(:forbidden)
    sign_in create(:user)
    expect {
      post home_census_entries_path(data[:home]), params: {census_entry: {effective_on: "2026-12-07", resident_count: "6"}}
    }.not_to change(CensusEntry, :count)
    expect(response).to have_http_status(:not_found)
  end

  it "create rejects a missing effective_on without persisting changes" do
    data = maple_census
    sign_in data[:marcus]
    expect {
      post home_census_entries_path(data[:home]), params: {census_entry: {effective_on: "", resident_count: "6"}}
    }.not_to change(CensusEntry, :count)
    expect(response).to have_http_status(:unprocessable_content)
  end
end
