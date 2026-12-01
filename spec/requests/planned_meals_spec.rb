require "rails_helper"

RSpec.describe "PlannedMeal", type: :request do
  include ActionView::RecordIdentifier

  it "show shows the requested record" do
    user = create(:user)
    descriptor_record = create(:recipe, home: nil, created_by: user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu, main_recipe: descriptor_record)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get planned_meal_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.main_recipe.name)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record))
  end

  it "show prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    get planned_meal_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(planned_meal_path(record))
  end

  it "show prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get planned_meal_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "edit accepts a permitted edit request" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_planned_meal_path(record)
    expect(response).to have_http_status(:ok)
  end

  it "edit prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    get edit_planned_meal_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(edit_planned_meal_path(record))
  end

  it "edit prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_planned_meal_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "edit_main_recipe_options lists the recipes whose name contains the search, ignoring case" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    matching = create(:recipe, home: nil, created_by: user, name: "name_updated")
    create(:recipe, home: nil, created_by: user, name: "name")
    get edit_planned_meal_main_recipe_options_path(record), params: {q: matching.name.upcase}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([{"label" => matching.name, "value" => matching.id}])
  end

  it "edit_main_recipe_options lists at most 20 recipes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    21.times do
      create(:recipe, home: nil, created_by: user)
    end
    get edit_planned_meal_main_recipe_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.length).to eq(20)
  end

  it "edit_main_recipe_options matches % and _ in the search literally" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    create(:recipe, home: nil, created_by: user, name: "name_updated")
    get edit_planned_meal_main_recipe_options_path(record), params: {q: "%_"}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([])
  end

  it "edit_main_recipe_options ignores a NUL byte in the search" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    matching = create(:recipe, home: nil, created_by: user, name: "name_updated")
    get edit_planned_meal_main_recipe_options_path(record), params: {q: "#{matching.name}\u0000"}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("value")).to include(matching.id)
  end

  it "edit_main_recipe_options never lists another account's recipes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    accessible = create(:recipe, home: nil, created_by: user)
    other_user = create(:user)
    inaccessible = create(:recipe, home: nil, created_by: other_user)
    get edit_planned_meal_main_recipe_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:ok)
    values = response.parsed_body.pluck("value")
    expect(values).to include(accessible.id)
    expect(values).not_to include(inaccessible.id)
  end

  it "edit_main_recipe_options refuses a signed-out request" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    get edit_planned_meal_main_recipe_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  it "edit_main_recipe_options refuses another account's record" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_planned_meal_main_recipe_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  it "edit_alternative_recipe_options lists the recipes whose name contains the search, ignoring case" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    matching = create(:recipe, home: nil, created_by: user, name: "name_updated")
    create(:recipe, home: nil, created_by: user, name: "name")
    get edit_planned_meal_alternative_recipe_options_path(record), params: {q: matching.name.upcase}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([{"label" => matching.name, "value" => matching.id}])
  end

  it "edit_alternative_recipe_options lists at most 20 recipes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    21.times do
      create(:recipe, home: nil, created_by: user)
    end
    get edit_planned_meal_alternative_recipe_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.length).to eq(20)
  end

  it "edit_alternative_recipe_options matches % and _ in the search literally" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    create(:recipe, home: nil, created_by: user, name: "name_updated")
    get edit_planned_meal_alternative_recipe_options_path(record), params: {q: "%_"}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([])
  end

  it "edit_alternative_recipe_options ignores a NUL byte in the search" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    matching = create(:recipe, home: nil, created_by: user, name: "name_updated")
    get edit_planned_meal_alternative_recipe_options_path(record), params: {q: "#{matching.name}\u0000"}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("value")).to include(matching.id)
  end

  it "edit_alternative_recipe_options never lists another account's recipes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    accessible = create(:recipe, home: nil, created_by: user)
    other_user = create(:user)
    inaccessible = create(:recipe, home: nil, created_by: other_user)
    get edit_planned_meal_alternative_recipe_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:ok)
    values = response.parsed_body.pluck("value")
    expect(values).to include(accessible.id)
    expect(values).not_to include(inaccessible.id)
  end

  it "edit_alternative_recipe_options refuses a signed-out request" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    get edit_planned_meal_alternative_recipe_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  it "edit_alternative_recipe_options refuses another account's record" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_planned_meal_alternative_recipe_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  it "update persists the submitted changes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    day_value = "tuesday"
    meal_value = "lunch"
    main_recipe_record = create(:recipe, home: nil, created_by: user)
    alternative_recipe_record = create(:recipe, home: nil, created_by: user)
    expect(record.day).not_to eq(day_value)
    patch planned_meal_path(record), params: {planned_meal: {day: day_value, meal: meal_value, main_recipe_id: main_recipe_record.id, alternative_recipe_id: alternative_recipe_record.id}}
    record.reload
    expect(response).to redirect_to(weekly_menu_path(record.weekly_menu_id))
    expect(record.day).to eq(day_value)
    expect(record.meal).to eq(meal_value)
    expect(record.main_recipe_id).to eq(main_recipe_record.id)
    expect(record.alternative_recipe_id).to eq(alternative_recipe_record.id)
  end

  it "update rejects a missing day without persisting changes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    meal_value = "lunch"
    main_recipe_record = create(:recipe, home: nil, created_by: user)
    alternative_recipe_record = create(:recipe, home: nil, created_by: user)
    original_attributes = record.attributes
    patch planned_meal_path(record), params: {planned_meal: {meal: meal_value, main_recipe_id: main_recipe_record.id, alternative_recipe_id: alternative_recipe_record.id, day: nil}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "update prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    day_value = "tuesday"
    meal_value = "lunch"
    main_recipe_record = create(:recipe)
    alternative_recipe_record = create(:recipe)
    original_attributes = record.attributes
    patch planned_meal_path(record), params: {planned_meal: {day: day_value, meal: meal_value, main_recipe_id: main_recipe_record.id, alternative_recipe_id: alternative_recipe_record.id}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to redirect_to("/login")
  end

  it "update prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    day_value = "tuesday"
    meal_value = "lunch"
    main_recipe_record = create(:recipe)
    alternative_recipe_record = create(:recipe)
    original_attributes = record.attributes
    patch planned_meal_path(record), params: {planned_meal: {day: day_value, meal: meal_value, main_recipe_id: main_recipe_record.id, alternative_recipe_id: alternative_recipe_record.id}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:not_found)
  end

  it "update rejects an inaccessible main_recipe" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    other_user = create(:user)
    inaccessible_main_recipe = create(:recipe, home: nil, created_by: other_user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    day_value = "tuesday"
    meal_value = "lunch"
    alternative_recipe_record = create(:recipe, home: nil, created_by: user)
    original_attributes = record.attributes
    patch planned_meal_path(record), params: {planned_meal: {day: day_value, meal: meal_value, alternative_recipe_id: alternative_recipe_record.id, main_recipe_id: inaccessible_main_recipe.id}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:not_found)
  end

  it "update rejects an inaccessible alternative_recipe" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    other_user = create(:user)
    inaccessible_alternative_recipe = create(:recipe, home: nil, created_by: other_user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    day_value = "tuesday"
    meal_value = "lunch"
    main_recipe_record = create(:recipe, home: nil, created_by: user)
    original_attributes = record.attributes
    patch planned_meal_path(record), params: {planned_meal: {day: day_value, meal: meal_value, main_recipe_id: main_recipe_record.id, alternative_recipe_id: inaccessible_alternative_recipe.id}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:not_found)
  end

  it "destroy removes the requested record" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete planned_meal_path(record)
    }.to change { PlannedMeal.exists?(record.id) }.from(true).to(false)
    expect(response).to have_http_status(:redirect)
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "destroy prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    expect {
      delete planned_meal_path(record)
    }.not_to change { PlannedMeal.exists?(record.id) }
    expect(response).to redirect_to("/login")
  end

  it "destroy prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    record = create(:planned_meal, weekly_menu: related_weekly_menu)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete planned_meal_path(record)
    }.not_to change { PlannedMeal.exists?(record.id) }
    expect(response).to have_http_status(:not_found)
  end
end
