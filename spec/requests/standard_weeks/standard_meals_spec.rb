require "rails_helper"

RSpec.describe "Standard menu week meals", type: :request do
  it "new prevents a guest from accessing protected records" do
    parent_record = create(:standard_week)
    get new_standard_week_standard_meal_path(parent_record)
    expect(response).to redirect_to("/login")
  end

  it "create prevents a guest from accessing protected records" do
    parent_record = create(:standard_week)
    submitted_values = {day: "monday", meal: "breakfast", main_recipe_id: create(:recipe).id, alternative_recipe_id: create(:recipe).id}
    expect {
      post standard_week_standard_meals_path(parent_record), params: {standard_meal: submitted_values}
    }.not_to change(StandardMeal, :count)
    expect(response).to redirect_to("/login")
  end

  it "new_main_recipe_options refuses a signed-out request" do
    parent_record = create(:standard_week)
    get new_standard_week_standard_meal_main_recipe_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  it "new_alternative_recipe_options refuses a signed-out request" do
    parent_record = create(:standard_week)
    get new_standard_week_standard_meal_alternative_recipe_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end
end
