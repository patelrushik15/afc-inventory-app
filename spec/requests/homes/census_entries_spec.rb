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
end
