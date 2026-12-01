require "rails_helper"

RSpec.describe "Recipe ingredients", type: :request do
  it "new prevents a guest from accessing protected records" do
    parent_record = create(:recipe)
    get new_recipe_ingredient_path(parent_record)
    expect(response).to redirect_to("/login")
  end

  it "create prevents a guest from accessing protected records" do
    parent_record = create(:recipe)
    submitted_values = {supply_item_id: create(:supply_item).id, quantity: BigDecimal("1.0"), unit: "unit"}
    expect {
      post recipe_ingredients_path(parent_record), params: {recipe_ingredient: submitted_values}
    }.not_to change(RecipeIngredient, :count)
    expect(response).to redirect_to("/login")
  end

  it "new_supply_item_options refuses a signed-out request" do
    parent_record = create(:recipe)
    get new_recipe_ingredient_supply_item_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end
end
