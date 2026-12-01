require "rails_helper"

RSpec.describe "Home home recipe versions", type: :request do
  it "new prevents a guest from accessing protected records" do
    parent_record = create(:home)
    get new_home_recipe_path(parent_record)
    expect(response).to redirect_to("/login")
  end

  it "create prevents a guest from accessing protected records" do
    parent_record = create(:home)
    submitted_values = {name: "name", meal_type: "breakfast", servings: 1, based_on_id: nil, source_url: "https://example.com", instructions: "instructions"}
    expect {
      post home_recipes_path(parent_record), params: {recipe: submitted_values}
    }.not_to change(Recipe, :count)
    expect(response).to redirect_to("/login")
  end

  it "new_based_on_options refuses a signed-out request" do
    parent_record = create(:home)
    get new_home_recipe_based_on_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end
end
