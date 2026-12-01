require "rails_helper"

RSpec.describe "RecipeIngredient", type: :request do
  include ActionView::RecordIdentifier

  it "show shows the requested record" do
    user = create(:user)
    descriptor_record = create(:supply_item, owner: user)
    related_recipe = create(:recipe, home: nil, created_by: user)
    record = create(:recipe_ingredient, recipe: related_recipe, supply_item: descriptor_record)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get recipe_ingredient_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.supply_item.name)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record))
  end

  it "show prevents a guest from accessing protected records" do
    user = create(:user)
    related_recipe = create(:recipe, home: nil, created_by: user)
    record = create(:recipe_ingredient, recipe: related_recipe)
    get recipe_ingredient_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(recipe_ingredient_path(record))
  end

  it "show prevents another account from accessing protected records" do
    owner = create(:user)
    related_recipe = create(:recipe, home: nil, created_by: owner)
    record = create(:recipe_ingredient, recipe: related_recipe)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get recipe_ingredient_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "edit accepts a permitted edit request" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_recipe_ingredient_path(record)
    expect(response).to have_http_status(:ok)
  end

  it "edit prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)
    get edit_recipe_ingredient_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(edit_recipe_ingredient_path(record))
  end

  it "edit prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_recipe_ingredient_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "edit_supply_item_options lists the supply items whose name contains the search, ignoring case" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    matching = create(:supply_item, owner: user, name: "name_updated")
    create(:supply_item, owner: user, name: "name")
    get edit_recipe_ingredient_supply_item_options_path(record), params: {q: matching.name.upcase}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([{"label" => matching.name, "value" => matching.id}])
  end

  it "edit_supply_item_options lists at most 20 supply items" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    21.times do
      create(:supply_item, owner: user)
    end
    get edit_recipe_ingredient_supply_item_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.length).to eq(20)
  end

  it "edit_supply_item_options matches % and _ in the search literally" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    create(:supply_item, owner: user, name: "name_updated")
    get edit_recipe_ingredient_supply_item_options_path(record), params: {q: "%_"}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([])
  end

  it "edit_supply_item_options ignores a NUL byte in the search" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    matching = create(:supply_item, owner: user, name: "name_updated")
    get edit_recipe_ingredient_supply_item_options_path(record), params: {q: "#{matching.name}\u0000"}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("value")).to include(matching.id)
  end

  it "edit_supply_item_options never lists another account's supply items" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    accessible = create(:supply_item, owner: user)
    other_user = create(:user)
    inaccessible = create(:supply_item, owner: other_user)
    get edit_recipe_ingredient_supply_item_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:ok)
    values = response.parsed_body.pluck("value")
    expect(values).to include(accessible.id)
    expect(values).not_to include(inaccessible.id)
  end

  it "edit_supply_item_options refuses a signed-out request" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)
    get edit_recipe_ingredient_supply_item_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  it "edit_supply_item_options refuses another account's record" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_recipe_ingredient_supply_item_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  it "update persists the submitted changes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    supply_item_record = create(:supply_item, owner: user)
    quantity_value = BigDecimal("2.0")
    unit_value = "unit_updated"
    expect(record.supply_item_id).not_to eq(supply_item_record.id)
    patch recipe_ingredient_path(record), params: {recipe_ingredient: {supply_item_id: supply_item_record.id, quantity: quantity_value, unit: unit_value}}
    record.reload
    expect(response).to redirect_to(recipe_path(record.recipe_id))
    expect(record.supply_item_id).to eq(supply_item_record.id)
    expect(record.quantity).to eq(quantity_value)
    expect(record.unit).to eq(unit_value)
  end

  it "update rejects a missing supply_item without persisting changes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    quantity_value = BigDecimal("2.0")
    unit_value = "unit_updated"
    original_attributes = record.attributes
    patch recipe_ingredient_path(record), params: {recipe_ingredient: {quantity: quantity_value, unit: unit_value, supply_item_id: nil}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "update prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)
    supply_item_record = create(:supply_item)
    quantity_value = BigDecimal("2.0")
    unit_value = "unit_updated"
    original_attributes = record.attributes
    patch recipe_ingredient_path(record), params: {recipe_ingredient: {supply_item_id: supply_item_record.id, quantity: quantity_value, unit: unit_value}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to redirect_to("/login")
  end

  it "update prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    supply_item_record = create(:supply_item)
    quantity_value = BigDecimal("2.0")
    unit_value = "unit_updated"
    original_attributes = record.attributes
    patch recipe_ingredient_path(record), params: {recipe_ingredient: {supply_item_id: supply_item_record.id, quantity: quantity_value, unit: unit_value}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:not_found)
  end

  it "update rejects an inaccessible supply_item" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)
    other_user = create(:user)
    inaccessible_supply_item = create(:supply_item, owner: other_user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    quantity_value = BigDecimal("2.0")
    unit_value = "unit_updated"
    original_attributes = record.attributes
    patch recipe_ingredient_path(record), params: {recipe_ingredient: {quantity: quantity_value, unit: unit_value, supply_item_id: inaccessible_supply_item.id}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:not_found)
  end

  it "destroy removes the requested record" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete recipe_ingredient_path(record)
    }.to change { RecipeIngredient.exists?(record.id) }.from(true).to(false)
    expect(response).to have_http_status(:redirect)
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "destroy prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)
    expect {
      delete recipe_ingredient_path(record)
    }.not_to change { RecipeIngredient.exists?(record.id) }
    expect(response).to redirect_to("/login")
  end

  it "destroy prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete recipe_ingredient_path(record)
    }.not_to change { RecipeIngredient.exists?(record.id) }
    expect(response).to have_http_status(:not_found)
  end
end
