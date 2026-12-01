require "rails_helper"

RSpec.describe "Home weekly menus", type: :request do
  it "new prevents a guest from accessing protected records" do
    parent_record = create(:home)
    get new_home_weekly_menu_path(parent_record)
    expect(response).to redirect_to("/login")
  end

  it "create prevents a guest from accessing protected records" do
    parent_record = create(:home)
    submitted_values = {week_of: Date.new(2000, 1, 1, Date::GREGORIAN), standard_week_id: nil}
    expect {
      post home_weekly_menus_path(parent_record), params: {weekly_menu: submitted_values}
    }.not_to change(WeeklyMenu, :count)
    expect(response).to redirect_to("/login")
  end

  it "new_standard_week_options refuses a signed-out request" do
    parent_record = create(:home)
    get new_home_weekly_menu_standard_week_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  it "create copies the chosen standard week's meals into the home's week" do
    owner = create(:user)
    maple = create(:home, owner:)
    birch = create(:home, owner:)
    manager = create(:membership, home: maple, role: "house_manager").user
    week_one = create(:standard_week, owner:, name: "Week 1")
    recipe = ->(name) { create(:recipe, created_by: owner, name:) }
    oats = recipe.call("Overnight oats")
    eggs = recipe.call("Veggie scrambled eggs")
    create(:standard_meal, standard_week: week_one, day: "monday", meal: "breakfast", main_recipe: oats, alternative_recipe: eggs)
    create(:standard_meal, standard_week: week_one, day: "monday", meal: "dinner", main_recipe: recipe.call("Turkey chili"), alternative_recipe: recipe.call("Cheesy pasta bake"))
    create(:standard_meal, standard_week: week_one, day: "tuesday", meal: "breakfast", main_recipe: eggs, alternative_recipe: oats)
    birch_menu = create(:weekly_menu, home: birch, week_of: Date.new(2026, 12, 7), standard_week: week_one)
    birch_menu.copy_standard_meals!
    post "/login", params: {email: manager.email, password: "a sufficiently long password"}

    expect {
      post home_weekly_menus_path(maple), params: {weekly_menu: {week_of: "2026-12-07", standard_week_id: week_one.id}}
    }.to change(WeeklyMenu, :count).by(1).and change(PlannedMeal, :count).by(3)

    expect(response).to redirect_to(home_weekly_menus_path(maple))
    menu = maple.weekly_menus.sole
    expect(menu.planned_meals.order(:day, :meal).map { |meal| [meal.day, meal.meal, meal.main_recipe.name, meal.alternative_recipe.name] }).to eq([
      ["monday", "breakfast", "Overnight oats", "Veggie scrambled eggs"],
      ["monday", "dinner", "Turkey chili", "Cheesy pasta bake"],
      ["tuesday", "breakfast", "Veggie scrambled eggs", "Overnight oats"]
    ])

    monday_dinner = menu.planned_meals.find_by!(day: "monday", meal: "dinner")
    monday_dinner.update!(main_recipe: recipe.call("Black bean and rice bowls"))
    expect(week_one.standard_meals.find_by!(day: "monday", meal: "dinner").main_recipe.name).to eq("Turkey chili")
    expect(birch_menu.planned_meals.find_by!(day: "monday", meal: "dinner").main_recipe.name).to eq("Turkey chili")
  end

  it "create without a standard week starts an empty week" do
    owner = create(:user)
    home = create(:home, owner:)
    post "/login", params: {email: owner.email, password: "a sufficiently long password"}

    expect {
      post home_weekly_menus_path(home), params: {weekly_menu: {week_of: "2026-12-07", standard_week_id: ""}}
    }.to change(WeeklyMenu, :count).by(1).and not_change(PlannedMeal, :count)
  end

  it "create copies nothing when the week is refused" do
    owner = create(:user)
    home = create(:home, owner:)
    week_one = create(:standard_week, owner:)
    create(:standard_meal, standard_week: week_one)
    create(:weekly_menu, home:, week_of: Date.new(2026, 12, 7))
    post "/login", params: {email: owner.email, password: "a sufficiently long password"}

    expect {
      post home_weekly_menus_path(home), params: {weekly_menu: {week_of: "2026-12-07", standard_week_id: week_one.id}}
    }.to not_change(WeeklyMenu, :count).and not_change(PlannedMeal, :count)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "create refuses a caregiver" do
    home = create(:home)
    caregiver = create(:membership, home:, role: "caregiver").user
    week_one = create(:standard_week, owner: home.owner)
    post "/login", params: {email: caregiver.email, password: "a sufficiently long password"}

    expect {
      post home_weekly_menus_path(home), params: {weekly_menu: {week_of: "2026-12-07", standard_week_id: week_one.id}}
    }.not_to change(WeeklyMenu, :count)
    expect(response).to have_http_status(:forbidden)
  end
end
