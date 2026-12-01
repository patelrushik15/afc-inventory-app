require "rails_helper"

RSpec.describe "Weekly menu meals", type: :request do
  it "new prevents a guest from accessing protected records" do
    parent_record = create(:weekly_menu)
    get new_weekly_menu_planned_meal_path(parent_record)
    expect(response).to redirect_to("/login")
  end

  it "create prevents a guest from accessing protected records" do
    parent_record = create(:weekly_menu)
    submitted_values = {day: "monday", meal: "breakfast", main_recipe_id: create(:recipe).id, alternative_recipe_id: create(:recipe).id}
    expect {
      post weekly_menu_planned_meals_path(parent_record), params: {planned_meal: submitted_values}
    }.not_to change(PlannedMeal, :count)
    expect(response).to redirect_to("/login")
  end

  it "new_main_recipe_options refuses a signed-out request" do
    parent_record = create(:weekly_menu)
    get new_weekly_menu_planned_meal_main_recipe_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  it "new_alternative_recipe_options refuses a signed-out request" do
    parent_record = create(:weekly_menu)
    get new_weekly_menu_planned_meal_alternative_recipe_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end
end
