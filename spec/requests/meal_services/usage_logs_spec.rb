require "rails_helper"

RSpec.describe "Meal served usage logged", type: :request do
  include ActionView::RecordIdentifier

  it "index lists accessible records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    related_planned_meal = create(:planned_meal, weekly_menu: related_weekly_menu)
    parent_record = create(:meal_service, planned_meal: related_planned_meal)
    related_home = create(:home, owner: user)
    record = create(:inventory_log, home: related_home, meal_service: parent_record)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    dom_prefix = dom_id(parent_record, :usage_logs)
    get meal_service_usage_logs_path(parent_record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record, dom_prefix))
    get meal_service_path(parent_record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record, dom_prefix))
  end

  it "index prevents another account from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    related_planned_meal = create(:planned_meal, weekly_menu: related_weekly_menu)
    parent_record = create(:meal_service, planned_meal: related_planned_meal)
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:inventory_log, home: related_home, meal_service: parent_record)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    dom_prefix = dom_id(parent_record, :usage_logs)
    get meal_service_usage_logs_path(parent_record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).not_to include(dom_id(record, dom_prefix))
    get meal_service_path(parent_record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).not_to include(dom_id(record, dom_prefix))
  end
end
