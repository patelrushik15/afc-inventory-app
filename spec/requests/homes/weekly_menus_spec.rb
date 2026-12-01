require "rails_helper"

RSpec.describe "Home weekly menus", type: :request do
  it "new prevents a guest from accessing protected records" do
    parent_record = create(:home)
    get new_home_weekly_menu_path(parent_record)
    expect(response).to redirect_to("/login")
  end

  it "create prevents a guest from accessing protected records" do
    parent_record = create(:home)
    submitted_values = {week_of: Date.new(2000, 1, 1, Date::GREGORIAN), standard_week_id: nil}
    expect {
      post home_weekly_menus_path(parent_record), params: {weekly_menu: submitted_values}
    }.not_to change(WeeklyMenu, :count)
    expect(response).to redirect_to("/login")
  end

  it "new_standard_week_options refuses a signed-out request" do
    parent_record = create(:home)
    get new_home_weekly_menu_standard_week_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end
end
