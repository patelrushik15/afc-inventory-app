require "rails_helper"

RSpec.describe "MenuChangeRequest", type: :request do
  include ActionView::RecordIdentifier

  it "index lists accessible records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    related_planned_meal = create(:planned_meal, weekly_menu: related_weekly_menu)
    record = create(:menu_change_request, planned_meal: related_planned_meal)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get menu_change_requests_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.reason)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record, :list))
  end

  it "index prevents a guest from accessing protected records" do
    get menu_change_requests_path
    expect(response).to redirect_to("/login")
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(menu_change_requests_path)
  end

  it "index prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    related_planned_meal = create(:planned_meal, weekly_menu: related_weekly_menu)
    record = create(:menu_change_request, planned_meal: related_planned_meal)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get menu_change_requests_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).not_to include(dom_id(record, :list))
  end

  it "show shows the requested record" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    related_planned_meal = create(:planned_meal, weekly_menu: related_weekly_menu)
    record = create(:menu_change_request, planned_meal: related_planned_meal)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get menu_change_request_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.reason)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record))
  end

  it "show prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    related_planned_meal = create(:planned_meal, weekly_menu: related_weekly_menu)
    record = create(:menu_change_request, planned_meal: related_planned_meal)
    get menu_change_request_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(menu_change_request_path(record))
  end

  it "show prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    related_planned_meal = create(:planned_meal, weekly_menu: related_weekly_menu)
    record = create(:menu_change_request, planned_meal: related_planned_meal)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get menu_change_request_path(record)
    expect(response).to have_http_status(:not_found)
  end
end
