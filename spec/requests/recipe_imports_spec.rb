require "rails_helper"

RSpec.describe "Recipe import from a link", type: :request do
  let(:url) { "https://recipes.example.com/easy-turkey-chili" }

  def sign_in(user)
    reset!
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
  end

  def maple
    owner = create(:user, name: "Dana Okafor")
    home = create(:home, owner:, name: "Maple House")
    items = {
      turkey: create(:supply_item, owner:, name: "Frozen ground turkey", unit: "lb", storage_type: "frozen"),
      beans: create(:supply_item, owner:, name: "Canned black beans", unit: "can"),
      vegetables: create(:supply_item, owner:, name: "Frozen mixed vegetables", unit: "lb", storage_type: "frozen"),
      oats: create(:supply_item, owner:, name: "Rolled oats", unit: "lb")
    }
    cook = create(:membership, home:, role: "cook", user: create(:user, name: "Priya Shah")).user
    caregiver = create(:membership, home:, role: "caregiver", user: create(:user, name: "Carlos Rivera")).user
    {owner:, home:, items:, cook:, caregiver:}
  end

  # The review form's fields as the browser would send them back.
  def review_fields(page)
    fields = page.css("form input[name^='recipe_import'], form textarea[name^='recipe_import']").to_h { |input| [input["name"], input["value"] || input.text] }
    page.css("form select[name^='recipe_import']").each { |select| fields[select["name"]] = select.at_css("option[selected]")&.[]("value").to_s }
    fields.reject { |name, _| name.start_with?("recipe_import[add_") }
  end

  it "reads the link and shows the review form with matched and unmatched rows, saving nothing" do
    data = maple
    stub_recipe_page(url, recipe_page(RecipePages::CHILI))
    sign_in data[:cook]

    expect {
      post review_home_recipe_import_path(data[:home]), params: {url:}
    }.not_to change(Recipe, :count)

    expect(response).to have_http_status(:ok)
    page = response.parsed_body
    expect(page.at_css("h1").text).to eq("Review imported recipe")
    expect(page.text).to include("From recipes.example.com · nothing is saved until you press Save")
    expect(page.at_css("#recipe_import_name")["value"]).to eq("Easy turkey chili")
    expect(page.at_css("#recipe_import_servings")["value"]).to eq("8")
    expect(page.at_css("#recipe_import_meal_type option[selected]")["value"]).to eq("dinner")
    expect(page.at_css("#recipe_import_instructions").text.strip).to eq("Brown the turkey.\nAdd beans and vegetables. Simmer 30 minutes.")
    rows = page.css("#import-row-0, #import-row-1, #import-row-2, #import-row-3")
    expect(rows.map { |row| row.at_css("select option[selected]")&.text }).to eq(["Frozen ground turkey", "Canned black beans", "Frozen mixed vegetables", nil])
    expect(rows.map { |row| row.at_css("input[name$='[quantity]']")["value"] }).to eq(%w[2 3 1 1])
    expect(rows.map { |row| row.at_css("input[name$='[unit]']")["value"] }).to eq(%w[lb can bag tbsp])
    expect(rows[3].at_css(".badge").text).to eq("Not matched")
    expect(rows[0].at_css(".badge")).to be_nil
  end

  it "saves servings 6 and three ingredients after changing servings and removing chili powder" do
    data = maple
    stub_recipe_page(url, recipe_page(RecipePages::CHILI))
    sign_in data[:cook]
    post review_home_recipe_import_path(data[:home]), params: {url:}
    fields = review_fields(response.parsed_body)

    post review_home_recipe_import_path(data[:home]), params: fields.merge("remove" => "3")
    expect(response).to have_http_status(:ok)
    fields = review_fields(response.parsed_body).merge("recipe_import[servings]" => "6")
    expect(fields.keys.grep(/\[rows\]\[\d+\]\[supply_item_id\]/).size).to eq(3)

    expect {
      post home_recipe_import_path(data[:home]), params: fields
    }.to change(Recipe, :count).by(1).and change(RecipeIngredient, :count).by(3)

    recipe = Recipe.order(:created_at).last
    expect(response).to redirect_to(recipe_path(recipe))
    expect(flash[:success]).to eq("Easy turkey chili saved from the link.")
    expect(recipe).to have_attributes(name: "Easy turkey chili", servings: 6, meal_type: "dinner", home: data[:home],
      created_by: data[:cook], source_url: url, instructions: "Brown the turkey.\nAdd beans and vegetables. Simmer 30 minutes.")
    expect(recipe.ingredients.preload(:supply_item).map { |ingredient| [ingredient.supply_item.name, ingredient.quantity, ingredient.unit] }).to contain_exactly(
      ["Frozen ground turkey", BigDecimal(2), "lb"], ["Canned black beans", BigDecimal(3), "can"], ["Frozen mixed vegetables", BigDecimal(1), "bag"]
    )
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "Add appends a row with the item's unit, without saving" do
    data = maple
    stub_recipe_page(url, recipe_page(RecipePages::CHILI))
    sign_in data[:cook]
    post review_home_recipe_import_path(data[:home]), params: {url:}
    fields = review_fields(response.parsed_body)

    expect {
      post review_home_recipe_import_path(data[:home]),
        params: fields.merge("add" => "1", "recipe_import[add_supply_item_id]" => data[:items][:oats].id, "recipe_import[add_quantity]" => "1.5")
    }.not_to change(Recipe, :count)

    added = response.parsed_body.at_css("#import-row-4")
    expect(added.text).to include("Added here")
    expect(added.at_css("select option[selected]").text).to eq("Rolled oats")
    expect(added.at_css("input[name$='[quantity]']")["value"]).to eq("1.5")
    expect(added.at_css("input[name$='[unit]']")["value"]).to eq("lb")
  end

  it "Save with an unmatched line shows the error on that row and saves nothing" do
    data = maple
    stub_recipe_page(url, recipe_page(RecipePages::CHILI))
    sign_in data[:cook]
    post review_home_recipe_import_path(data[:home]), params: {url:}

    expect {
      post home_recipe_import_path(data[:home]), params: review_fields(response.parsed_body)
    }.to not_change(Recipe, :count).and not_change(RecipeIngredient, :count)

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body.at_css("#recipe_import_rows_3_errors").text).to eq("Not matched. Choose a supply item or remove this line.")
    expect(response.parsed_body.at_css("#recipe_import_rows_3_supply_item_id")["aria-invalid"]).to eq("true")
    expect(response.parsed_body.at_css("#recipe_import_rows_0_errors")).to be_nil
  end

  it "Save keeps the form with field errors for a blank name or servings below 1" do
    data = maple
    sign_in data[:cook]
    params = {"recipe_import[name]" => "", "recipe_import[servings]" => "0", "recipe_import[source_url]" => url,
              "recipe_import[rows][0][quantity]" => "2", "recipe_import[rows][0][supply_item_id]" => data[:items][:turkey].id}

    expect { post home_recipe_import_path(data[:home]), params: }.not_to change(Recipe, :count)

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body.at_css("#recipe_import_name_errors").text).to include("can't be blank")
    expect(response.parsed_body.at_css("#recipe_import_servings_errors").text).to include("must be greater than or equal to 1")
  end

  it "shows No recipe found for a page without Recipe data and saves nothing" do
    data = maple
    stub_recipe_page(url, recipe_page({"@type" => "Article", "name" => "News"}))
    sign_in data[:cook]

    expect { post review_home_recipe_import_path(data[:home]), params: {url:} }.not_to change(Recipe, :count)

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body.at_css("#url_errors").text).to start_with("No recipe found at that link")
    expect(response.parsed_body.at_css("#url")["value"]).to eq(url)
  end

  it "refuses a private address or a non-web link with a message, without fetching" do
    data = maple
    sign_in data[:cook]

    post review_home_recipe_import_path(data[:home]), params: {url: "http://169.254.169.254/latest/meta-data"}
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body.at_css("#url_errors").text).to eq("That link points to a private or local address, which can't be read.")

    post review_home_recipe_import_path(data[:home]), params: {url: "file:///etc/passwd"}
    expect(response.parsed_body.at_css("#url_errors").text).to eq("Enter a full web address starting with http:// or https://.")
  end

  it "refuses a row naming an item outside the home owner's catalog" do
    data = maple
    sign_in data[:cook]
    params = {"recipe_import[name]" => "Chili", "recipe_import[servings]" => "8",
              "recipe_import[rows][0][quantity]" => "2", "recipe_import[rows][0][supply_item_id]" => create(:supply_item).id}

    expect { post home_recipe_import_path(data[:home]), params: }.not_to change(Recipe, :count)
    expect(response).to have_http_status(:not_found)
  end

  it "admits Cooks, House Managers, and the Owner to a home's import but not a Caregiver or a stranger" do
    data = maple
    sign_in data[:caregiver]
    get new_home_recipe_import_path(data[:home])
    expect(response).to have_http_status(:forbidden)
    post review_home_recipe_import_path(data[:home]), params: {url:}
    expect(response).to have_http_status(:forbidden)
    post home_recipe_import_path(data[:home]), params: {"recipe_import[name]" => "Chili", "recipe_import[servings]" => "8"}
    expect(response).to have_http_status(:forbidden)

    sign_in create(:user)
    get new_home_recipe_import_path(data[:home])
    expect(response).to have_http_status(:not_found)

    [data[:cook], data[:owner], create(:membership, home: data[:home], role: "house_manager").user].each do |person|
      sign_in person
      get new_home_recipe_import_path(data[:home])
      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.text).to include("Import a recipe from a link", "For Maple House")
    end
  end

  it "saves a shared recipe for the Owner and refuses a shared import to staff" do
    data = maple
    sign_in data[:owner]
    params = {"recipe_import[name]" => "Turkey chili", "recipe_import[servings]" => "8", "recipe_import[source_url]" => url,
              "recipe_import[rows][0][quantity]" => "2", "recipe_import[rows][0][unit]" => "lb", "recipe_import[rows][0][supply_item_id]" => data[:items][:turkey].id}

    expect { post recipe_import_path, params: }.to change(Recipe.where(home_id: nil, created_by: data[:owner]), :count).by(1)

    sign_in data[:cook]
    get new_recipe_import_path
    expect(response).to have_http_status(:forbidden)
    expect { post recipe_import_path, params: }.not_to change(Recipe, :count)
    expect(response).to have_http_status(:forbidden)
  end

  it "sends a guest to sign in" do
    data = maple
    get new_home_recipe_import_path(data[:home])
    expect(response).to redirect_to("/login")
    post review_recipe_import_path, params: {url:}
    expect(response).to redirect_to("/login")
  end
end
