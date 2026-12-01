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

  def sign_in(user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
  end

  def menu_change_request_in_home(home, **attributes)
    planned_meal = create(:planned_meal, weekly_menu: create(:weekly_menu, home: home))
    create(:menu_change_request, planned_meal: planned_meal, **attributes)
  end

  it "approve moves status from requested to approved and applies the change to the planned meal" do
    user = create(:user)
    record = menu_change_request_in_home(create(:home, owner: user))
    planned_meal = record.planned_meal
    original_alternative = planned_meal.alternative_recipe
    sign_in(user)
    patch approve_menu_change_request_path(record)
    expect(response).to redirect_to(menu_change_request_path(record))
    expect(response).to have_http_status(:see_other)
    expect(flash[:success]).to be_present
    expect(record.reload.status).to eq("approved")
    expect(record.decided_at).to be_present
    expect(planned_meal.reload).to have_attributes(main_recipe: record.proposed_main_recipe, alternative_recipe: original_alternative)
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "approve is allowed to the home's House Manager" do
    home = create(:home)
    house_manager = create(:membership, home: home, role: "house_manager").user
    record = menu_change_request_in_home(home)
    sign_in(house_manager)
    get menu_change_request_path(record)
    expect(response.parsed_body.css("form[action='#{approve_menu_change_request_path(record)}']")).to be_present
    patch approve_menu_change_request_path(record)
    expect(response).to have_http_status(:see_other)
    expect(record.reload.status).to eq("approved")
  end

  it "approve refuses a caregiver of the home and hides the button" do
    home = create(:home)
    caregiver = create(:membership, home: home, role: "caregiver").user
    record = menu_change_request_in_home(home)
    original_main = record.planned_meal.main_recipe
    sign_in(caregiver)
    get menu_change_request_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("form[action='#{approve_menu_change_request_path(record)}']")).to be_empty
    patch approve_menu_change_request_path(record)
    expect(response).to have_http_status(:forbidden)
    expect(record.reload.status).to eq("requested")
    expect(record.planned_meal.reload.main_recipe).to eq(original_main)
  end

  it "approve refuses another account" do
    record = menu_change_request_in_home(create(:home))
    sign_in(create(:user))
    patch approve_menu_change_request_path(record)
    expect(response).to have_http_status(:not_found)
    expect(record.reload.status).to eq("requested")
  end

  it "approve sends a guest to sign in" do
    record = menu_change_request_in_home(create(:home))
    patch approve_menu_change_request_path(record)
    expect(response).to redirect_to("/login")
    expect(record.reload.status).to eq("requested")
  end

  it "approve refuses status rejected and leaves the planned meal unchanged" do
    user = create(:user)
    record = menu_change_request_in_home(create(:home, owner: user))
    record.reject!
    original_main = record.planned_meal.main_recipe
    sign_in(user)
    patch approve_menu_change_request_path(record)
    expect(response).to redirect_to(menu_change_request_path(record))
    expect(flash[:alert]).to be_present
    expect(record.reload.status).to eq("rejected")
    expect(record.planned_meal.reload.main_recipe).to eq(original_main)
  end

  it "reject moves status from requested to rejected without changing the planned meal" do
    user = create(:user)
    record = menu_change_request_in_home(create(:home, owner: user))
    original_main = record.planned_meal.main_recipe
    sign_in(user)
    patch reject_menu_change_request_path(record)
    expect(response).to redirect_to(menu_change_request_path(record))
    expect(flash[:success]).to be_present
    expect(record.reload.status).to eq("rejected")
    expect(record.planned_meal.reload.main_recipe).to eq(original_main)
  end
end
