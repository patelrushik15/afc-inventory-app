require "rails_helper"

RSpec.describe "Importing a recipe from a link", type: :system do
  def sign_in(account)
    visit "/login"
    fill_in "email", with: account.email
    fill_in "password", with: "a sufficiently long password"
    find("form[action='/login']").find("[type=submit]").click
    expect(page).not_to have_current_path("/login", ignore_query: true)
    wait_for_turbo
  end

  it "reviews, edits, and saves an imported recipe as a home version" do
    owner = create(:user, name: "Dana Okafor")
    home = create(:home, owner:, name: "Maple House")
    create(:supply_item, owner:, name: "Frozen ground turkey", unit: "lb", storage_type: "frozen")
    create(:supply_item, owner:, name: "Canned black beans", unit: "can")
    create(:supply_item, owner:, name: "Frozen mixed vegetables", unit: "lb", storage_type: "frozen")
    priya = create(:membership, home:, role: "cook", user: create(:user, name: "Priya Shah")).user
    url = "https://recipes.example.com/easy-turkey-chili"
    stub_recipe_page(url, recipe_page(RecipePages::CHILI))
    sign_in priya

    visit home_recipes_path(home)
    click_link "Import from link"
    wait_for_turbo
    fill_in "Recipe link", with: url
    click_button "Read recipe"
    wait_for_turbo

    expect(page).to have_css("h1", text: "Review imported recipe")
    expect(page).to have_field("Name", with: "Easy turkey chili")
    expect(page).to have_css("#import-row-3 .badge", text: "Not matched")

    click_button "Save recipe"
    wait_for_turbo
    expect(page).to have_css("#recipe_import_rows_3_errors", text: "Not matched. Choose a supply item or remove this line.")
    expect(Recipe.count).to eq(0)

    fill_in "Servings per batch", with: "6"
    within("#import-row-3") { click_button "Remove" }
    wait_for_turbo
    expect(page).to have_no_css("#import-row-3")
    expect(page).to have_field("Servings per batch", with: "6")

    click_button "Save recipe"
    wait_for_turbo

    expect(page).to have_css("h1", text: "Easy turkey chili")
    expect(page).to have_text("Easy turkey chili saved from the link.")
    recipe = Recipe.find_by!(name: "Easy turkey chili")
    expect(recipe).to have_attributes(servings: 6, home:, source_url: url)
    expect(recipe.ingredients.count).to eq(3)
  end

  it "says when the page has no recipe data" do
    owner = create(:user)
    home = create(:home, owner:, name: "Maple House")
    url = "https://news.example.com/article"
    stub_recipe_page(url, recipe_page({"@type" => "Article", "name" => "News"}))
    sign_in owner

    visit new_home_recipe_import_path(home)
    fill_in "Recipe link", with: url
    click_button "Read recipe"
    wait_for_turbo

    expect(page).to have_text("No recipe found at that link")
    expect(Recipe.count).to eq(0)
  end
end
