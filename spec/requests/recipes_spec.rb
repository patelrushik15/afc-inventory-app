require "rails_helper"

RSpec.describe "Recipe", type: :request do
  include ActionView::RecordIdentifier

  it "index lists accessible records" do
    user = create(:user)
    record = create(:recipe, home: nil, created_by: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get recipes_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.name)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record, :list))
  end

  it "index prevents a guest from accessing protected records" do
    get recipes_path
    expect(response).to redirect_to("/login")
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(recipes_path)
  end

  it "index prevents another account from accessing protected records" do
    owner = create(:user)
    record = create(:recipe, home: nil, created_by: owner)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get recipes_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).not_to include(dom_id(record, :list))
  end

  it "show shows the requested record" do
    user = create(:user)
    record = create(:recipe, home: nil, created_by: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get recipe_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.name)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record))
  end

  it "show prevents a guest from accessing protected records" do
    user = create(:user)
    record = create(:recipe, home: nil, created_by: user)
    get recipe_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(recipe_path(record))
  end

  it "show prevents another account from accessing protected records" do
    owner = create(:user)
    record = create(:recipe, home: nil, created_by: owner)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get recipe_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "new prevents a guest from accessing protected records" do
    get new_recipe_path
    expect(response).to redirect_to("/login")
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(new_recipe_path)
  end

  it "new_based_on_options refuses a signed-out request" do
    get new_recipe_based_on_options_path, params: {q: ""}
    expect(response).to have_http_status(:forbidden)
  end

  it "create persists the submitted values" do
    user = create(:user)
    create(:home, owner: user) # shared recipes are added by someone who owns a home
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    name_value = "name"
    meal_type_value = "breakfast"
    servings_value = 1
    source_url_value = "https://example.com"
    instructions_value = "instructions"
    existing_ids = Recipe.pluck(:id)
    expect {
      post recipes_path, params: {recipe: {name: name_value, meal_type: meal_type_value, servings: servings_value, based_on_id: nil, source_url: source_url_value, instructions: instructions_value}}
    }.to change(Recipe, :count).by(1)
    record = Recipe.where.not(id: existing_ids).sole
    expect(response).to have_http_status(:redirect)
    expect(response.location).to be_present
    expect(record.name).to eq(name_value)
    expect(record.meal_type).to eq(meal_type_value)
    expect(record.servings).to eq(servings_value)
    expect(record.based_on_id).to eq(nil)
    expect(record.source_url).to eq(source_url_value)
    expect(record.instructions).to eq(instructions_value)
  end

  it "create rejects a missing name without persisting changes" do
    user = create(:user)
    create(:home, owner: user) # shared recipes are added by someone who owns a home
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    meal_type_value = "breakfast"
    servings_value = 1
    source_url_value = "https://example.com"
    instructions_value = "instructions"
    expect {
      post recipes_path, params: {recipe: {meal_type: meal_type_value, servings: servings_value, based_on_id: nil, source_url: source_url_value, instructions: instructions_value, name: nil}}
    }.not_to change(Recipe, :count)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "create prevents a guest from accessing protected records" do
    name_value = "name"
    meal_type_value = "breakfast"
    servings_value = 1
    source_url_value = "https://example.com"
    instructions_value = "instructions"
    expect {
      post recipes_path, params: {recipe: {name: name_value, meal_type: meal_type_value, servings: servings_value, based_on_id: nil, source_url: source_url_value, instructions: instructions_value}}
    }.not_to change(Recipe, :count)
    expect(response).to redirect_to("/login")
  end

  it "create rejects an inaccessible based_on" do
    user = create(:user)
    create(:home, owner: user) # shared recipes are added by someone who owns a home
    other_user = create(:user)
    inaccessible_based_on = create(:recipe, home: nil, created_by: other_user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    name_value = "name"
    meal_type_value = "breakfast"
    servings_value = 1
    source_url_value = "https://example.com"
    instructions_value = "instructions"
    expect {
      post recipes_path, params: {recipe: {name: name_value, meal_type: meal_type_value, servings: servings_value, source_url: source_url_value, instructions: instructions_value, based_on_id: inaccessible_based_on.id}}
    }.not_to change(Recipe, :count)
    expect(response).to have_http_status(:not_found)
  end

  it "edit accepts a permitted edit request" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:recipe, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_recipe_path(record)
    expect(response).to have_http_status(:ok)
  end

  it "edit prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:recipe, home: related_home)
    get edit_recipe_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(edit_recipe_path(record))
  end

  it "edit prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:recipe, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_recipe_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "edit_based_on_options lists the recipes whose name contains the search, ignoring case" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:recipe, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    matching = create(:recipe, home: nil, created_by: user, name: "name_updated")
    create(:recipe, home: nil, created_by: user, name: "name")
    get edit_recipe_based_on_options_path(record), params: {q: matching.name.upcase}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([{"label" => matching.name, "value" => matching.id}])
  end

  it "edit_based_on_options lists at most 20 recipes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:recipe, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    21.times do
      create(:recipe, home: nil, created_by: user)
    end
    get edit_recipe_based_on_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.length).to eq(20)
  end

  it "edit_based_on_options matches % and _ in the search literally" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:recipe, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    create(:recipe, home: nil, created_by: user, name: "name_updated")
    get edit_recipe_based_on_options_path(record), params: {q: "%_"}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([])
  end

  it "edit_based_on_options ignores a NUL byte in the search" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:recipe, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    matching = create(:recipe, home: nil, created_by: user, name: "name_updated")
    get edit_recipe_based_on_options_path(record), params: {q: "#{matching.name}\u0000"}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("value")).to include(matching.id)
  end

  it "edit_based_on_options never lists another account's recipes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:recipe, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    accessible = create(:recipe, home: nil, created_by: user)
    other_user = create(:user)
    inaccessible = create(:recipe, home: nil, created_by: other_user)
    get edit_recipe_based_on_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:ok)
    values = response.parsed_body.pluck("value")
    expect(values).to include(accessible.id)
    expect(values).not_to include(inaccessible.id)
  end

  it "edit_based_on_options refuses a signed-out request" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:recipe, home: related_home)
    get edit_recipe_based_on_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  it "edit_based_on_options refuses another account's record" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:recipe, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_recipe_based_on_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  it "update persists the submitted changes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:recipe, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    name_value = "name_updated"
    meal_type_value = "lunch"
    servings_value = 2
    source_url_value = "https://example.com"
    instructions_value = "instructions_updated"
    expect(record.name).not_to eq(name_value)
    patch recipe_path(record), params: {recipe: {name: name_value, meal_type: meal_type_value, servings: servings_value, based_on_id: nil, source_url: source_url_value, instructions: instructions_value}}
    record.reload
    expect(response).to have_http_status(:redirect)
    expect(response.location).to be_present
    expect(record.name).to eq(name_value)
    expect(record.meal_type).to eq(meal_type_value)
    expect(record.servings).to eq(servings_value)
    expect(record.based_on_id).to eq(nil)
    expect(record.source_url).to eq(source_url_value)
    expect(record.instructions).to eq(instructions_value)
  end

  it "update rejects a missing name without persisting changes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:recipe, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    meal_type_value = "lunch"
    servings_value = 2
    source_url_value = "https://example.com"
    instructions_value = "instructions_updated"
    original_attributes = record.attributes
    patch recipe_path(record), params: {recipe: {meal_type: meal_type_value, servings: servings_value, based_on_id: nil, source_url: source_url_value, instructions: instructions_value, name: nil}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "update prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:recipe, home: related_home)
    name_value = "name_updated"
    meal_type_value = "lunch"
    servings_value = 2
    source_url_value = "https://example.com"
    instructions_value = "instructions_updated"
    original_attributes = record.attributes
    patch recipe_path(record), params: {recipe: {name: name_value, meal_type: meal_type_value, servings: servings_value, based_on_id: nil, source_url: source_url_value, instructions: instructions_value}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to redirect_to("/login")
  end

  it "update prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:recipe, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    name_value = "name_updated"
    meal_type_value = "lunch"
    servings_value = 2
    source_url_value = "https://example.com"
    instructions_value = "instructions_updated"
    original_attributes = record.attributes
    patch recipe_path(record), params: {recipe: {name: name_value, meal_type: meal_type_value, servings: servings_value, based_on_id: nil, source_url: source_url_value, instructions: instructions_value}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:not_found)
  end

  it "update rejects an inaccessible based_on" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:recipe, home: related_home)
    other_user = create(:user)
    inaccessible_based_on = create(:recipe, home: nil, created_by: other_user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    name_value = "name_updated"
    meal_type_value = "lunch"
    servings_value = 2
    source_url_value = "https://example.com"
    instructions_value = "instructions_updated"
    original_attributes = record.attributes
    patch recipe_path(record), params: {recipe: {name: name_value, meal_type: meal_type_value, servings: servings_value, source_url: source_url_value, instructions: instructions_value, based_on_id: inaccessible_based_on.id}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:not_found)
  end

  it "destroy removes the requested record" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:recipe, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete recipe_path(record)
    }.to change { Recipe.exists?(record.id) }.from(true).to(false)
    expect(response).to have_http_status(:redirect)
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "destroy prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:recipe, home: related_home)
    expect {
      delete recipe_path(record)
    }.not_to change { Recipe.exists?(record.id) }
    expect(response).to redirect_to("/login")
  end

  it "destroy prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:recipe, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete recipe_path(record)
    }.not_to change { Recipe.exists?(record.id) }
    expect(response).to have_http_status(:not_found)
  end
end
