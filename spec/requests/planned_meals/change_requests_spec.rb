require "rails_helper"

RSpec.describe "Planned meal change requests", type: :request do
  it "new accepts a permitted new-record request" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    parent_record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get new_planned_meal_change_request_path(parent_record)
    expect(response).to have_http_status(:ok)
  end

  it "new prevents a guest from accessing protected records" do
    parent_record = create(:planned_meal)
    get new_planned_meal_change_request_path(parent_record)
    expect(response).to redirect_to("/login")
  end

  it "new prevents another account from accessing protected records" do
    user = create(:user)
    owner = create(:user)
    related_home = create(:home, owner: owner)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    parent_record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get new_planned_meal_change_request_path(parent_record)
    expect(response).to have_http_status(:not_found)
  end

  it "create persists the submitted values" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    parent_record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    # menu_change_request.proposes_a_recipe needs a proposed recipe the account may read.
    proposed_main_recipe = create(:recipe, created_by: user)
    submitted_values = {proposed_main_recipe_id: proposed_main_recipe.id, proposed_alternative_recipe_id: nil, reason: "reason"}
    other_parent = create(:planned_meal)
    other_user = create(:user)
    existing_ids = MenuChangeRequest.pluck(:id)
    expect {
      post planned_meal_change_requests_path(parent_record), params: {menu_change_request: submitted_values.merge(planned_meal_id: other_parent.id, requested_by_id: other_user.id)}
    }.to change(MenuChangeRequest, :count).by(1)
    record = MenuChangeRequest.where.not(id: existing_ids).sole
    expect(response).to redirect_to(planned_meal_path(parent_record))
    expect(record).to have_attributes(**submitted_values)
    expect(record.planned_meal_id).to eq(parent_record.id)
    expect(record.requested_by_id).to eq(user.id)
  end

  it "create rejects a missing reason without persisting changes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    parent_record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    submitted_values = {proposed_main_recipe_id: nil, proposed_alternative_recipe_id: nil, reason: nil}
    expect {
      post planned_meal_change_requests_path(parent_record), params: {menu_change_request: submitted_values}
    }.not_to change(MenuChangeRequest, :count)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "create prevents a guest from accessing protected records" do
    parent_record = create(:planned_meal)
    submitted_values = {proposed_main_recipe_id: nil, proposed_alternative_recipe_id: nil, reason: "reason"}
    expect {
      post planned_meal_change_requests_path(parent_record), params: {menu_change_request: submitted_values}
    }.not_to change(MenuChangeRequest, :count)
    expect(response).to redirect_to("/login")
  end

  it "create prevents another account from accessing protected records" do
    user = create(:user)
    owner = create(:user)
    related_home = create(:home, owner: owner)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    parent_record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    submitted_values = {proposed_main_recipe_id: nil, proposed_alternative_recipe_id: nil, reason: "reason"}
    expect {
      post planned_meal_change_requests_path(parent_record), params: {menu_change_request: submitted_values}
    }.not_to change(MenuChangeRequest, :count)
    expect(response).to have_http_status(:not_found)
  end

  it "new_proposed_main_recipe_options lists the recipes whose name contains the search, ignoring case" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    parent_record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    matching = create(:recipe, home: nil, created_by: user, name: "name_updated")
    create(:recipe, home: nil, created_by: user, name: "name")
    get new_planned_meal_change_request_proposed_main_recipe_options_path(parent_record), params: {q: matching.name.upcase}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([{"label" => matching.name, "value" => matching.id}])
  end

  it "new_proposed_main_recipe_options lists at most 20 recipes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    parent_record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    21.times do
      create(:recipe, home: nil, created_by: user)
    end
    get new_planned_meal_change_request_proposed_main_recipe_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.length).to eq(20)
  end

  it "new_proposed_main_recipe_options matches % and _ in the search literally" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    parent_record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    create(:recipe, home: nil, created_by: user, name: "name_updated")
    get new_planned_meal_change_request_proposed_main_recipe_options_path(parent_record), params: {q: "%_"}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([])
  end

  it "new_proposed_main_recipe_options ignores a NUL byte in the search" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    parent_record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    matching = create(:recipe, home: nil, created_by: user, name: "name_updated")
    get new_planned_meal_change_request_proposed_main_recipe_options_path(parent_record), params: {q: "#{matching.name}\u0000"}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("value")).to include(matching.id)
  end

  it "new_proposed_main_recipe_options never lists another account's recipes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    parent_record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    accessible = create(:recipe, home: nil, created_by: user)
    other_user = create(:user)
    inaccessible = create(:recipe, home: nil, created_by: other_user)
    get new_planned_meal_change_request_proposed_main_recipe_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:ok)
    values = response.parsed_body.pluck("value")
    expect(values).to include(accessible.id)
    expect(values).not_to include(inaccessible.id)
  end

  it "new_proposed_main_recipe_options refuses a signed-out request" do
    parent_record = create(:planned_meal)
    get new_planned_meal_change_request_proposed_main_recipe_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  it "new_proposed_main_recipe_options refuses another account's parent" do
    user = create(:user)
    owner = create(:user)
    related_home = create(:home, owner: owner)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    parent_record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get new_planned_meal_change_request_proposed_main_recipe_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  it "new_proposed_alternative_recipe_options lists the recipes whose name contains the search, ignoring case" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    parent_record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    matching = create(:recipe, home: nil, created_by: user, name: "name_updated")
    create(:recipe, home: nil, created_by: user, name: "name")
    get new_planned_meal_change_request_proposed_alternative_recipe_options_path(parent_record), params: {q: matching.name.upcase}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([{"label" => matching.name, "value" => matching.id}])
  end

  it "new_proposed_alternative_recipe_options lists at most 20 recipes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    parent_record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    21.times do
      create(:recipe, home: nil, created_by: user)
    end
    get new_planned_meal_change_request_proposed_alternative_recipe_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.length).to eq(20)
  end

  it "new_proposed_alternative_recipe_options matches % and _ in the search literally" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    parent_record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    create(:recipe, home: nil, created_by: user, name: "name_updated")
    get new_planned_meal_change_request_proposed_alternative_recipe_options_path(parent_record), params: {q: "%_"}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([])
  end

  it "new_proposed_alternative_recipe_options ignores a NUL byte in the search" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    parent_record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    matching = create(:recipe, home: nil, created_by: user, name: "name_updated")
    get new_planned_meal_change_request_proposed_alternative_recipe_options_path(parent_record), params: {q: "#{matching.name}\u0000"}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("value")).to include(matching.id)
  end

  it "new_proposed_alternative_recipe_options never lists another account's recipes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    parent_record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    accessible = create(:recipe, home: nil, created_by: user)
    other_user = create(:user)
    inaccessible = create(:recipe, home: nil, created_by: other_user)
    get new_planned_meal_change_request_proposed_alternative_recipe_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:ok)
    values = response.parsed_body.pluck("value")
    expect(values).to include(accessible.id)
    expect(values).not_to include(inaccessible.id)
  end

  it "new_proposed_alternative_recipe_options refuses a signed-out request" do
    parent_record = create(:planned_meal)
    get new_planned_meal_change_request_proposed_alternative_recipe_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  it "new_proposed_alternative_recipe_options refuses another account's parent" do
    user = create(:user)
    owner = create(:user)
    related_home = create(:home, owner: owner)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    parent_record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get new_planned_meal_change_request_proposed_alternative_recipe_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end
end
