require "rails_helper"

RSpec.describe "Home", type: :request do
  include ActionView::RecordIdentifier

  it "index lists accessible records" do
    user = create(:user)
    record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get homes_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.name)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record, :list))
  end

  it "index prevents a guest from accessing protected records" do
    get homes_path
    expect(response).to redirect_to("/login")
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(homes_path)
  end

  it "index prevents another account from accessing protected records" do
    owner = create(:user)
    record = create(:home, owner: owner)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get homes_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).not_to include(dom_id(record, :list))
  end

  it "show shows the requested record" do
    user = create(:user)
    record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get home_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.name)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record))
  end

  it "show prevents a guest from accessing protected records" do
    user = create(:user)
    record = create(:home, owner: user)
    get home_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(home_path(record))
  end

  it "show prevents another account from accessing protected records" do
    owner = create(:user)
    record = create(:home, owner: owner)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get home_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "new accepts a permitted new-record request" do
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get new_home_path
    expect(response).to have_http_status(:ok)
  end

  it "new prevents a guest from accessing protected records" do
    get new_home_path
    expect(response).to redirect_to("/login")
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(new_home_path)
  end

  it "create persists the submitted values" do
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    name_value = "name"
    existing_ids = Home.pluck(:id)
    expect {
      post homes_path, params: {home: {name: name_value}}
    }.to change(Home, :count).by(1)
    record = Home.where.not(id: existing_ids).sole
    expect(response).to have_http_status(:redirect)
    expect(response.location).to be_present
    expect(record.name).to eq(name_value)
  end

  it "create rejects a missing name without persisting changes" do
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      post homes_path, params: {home: {name: nil}}
    }.not_to change(Home, :count)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "create prevents a guest from accessing protected records" do
    name_value = "name"
    expect {
      post homes_path, params: {home: {name: name_value}}
    }.not_to change(Home, :count)
    expect(response).to redirect_to("/login")
  end

  it "edit accepts a permitted edit request" do
    user = create(:user)
    record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_home_path(record)
    expect(response).to have_http_status(:ok)
  end

  it "edit prevents a guest from accessing protected records" do
    user = create(:user)
    record = create(:home, owner: user)
    get edit_home_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(edit_home_path(record))
  end

  it "edit prevents another account from accessing protected records" do
    owner = create(:user)
    record = create(:home, owner: owner)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_home_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "update persists the submitted changes" do
    user = create(:user)
    record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    name_value = "name_updated"
    expect(record.name).not_to eq(name_value)
    patch home_path(record), params: {home: {name: name_value}}
    record.reload
    expect(response).to have_http_status(:redirect)
    expect(response.location).to be_present
    expect(record.name).to eq(name_value)
  end

  it "update rejects a missing name without persisting changes" do
    user = create(:user)
    record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    original_attributes = record.attributes
    patch home_path(record), params: {home: {name: nil}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "update prevents a guest from accessing protected records" do
    user = create(:user)
    record = create(:home, owner: user)
    name_value = "name_updated"
    original_attributes = record.attributes
    patch home_path(record), params: {home: {name: name_value}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to redirect_to("/login")
  end

  it "update prevents another account from accessing protected records" do
    owner = create(:user)
    record = create(:home, owner: owner)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    name_value = "name_updated"
    original_attributes = record.attributes
    patch home_path(record), params: {home: {name: name_value}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:not_found)
  end

  it "destroy removes the requested record" do
    user = create(:user)
    record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete home_path(record)
    }.to change { Home.exists?(record.id) }.from(true).to(false)
    expect(response).to have_http_status(:redirect)
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "destroy prevents a guest from accessing protected records" do
    user = create(:user)
    record = create(:home, owner: user)
    expect {
      delete home_path(record)
    }.not_to change { Home.exists?(record.id) }
    expect(response).to redirect_to("/login")
  end

  it "destroy prevents another account from accessing protected records" do
    owner = create(:user)
    record = create(:home, owner: owner)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete home_path(record)
    }.not_to change { Home.exists?(record.id) }
    expect(response).to have_http_status(:not_found)
  end

  it "show lists the home's low stock items" do
    user = create(:user)
    record = create(:home, owner: user)
    milk = create(:stock_level, home: record, supply_item: create(:supply_item, owner: user, name: "Whole milk"), on_hand: 1, buffer_quantity: 1)
    turkey = create(:stock_level, home: record, supply_item: create(:supply_item, owner: user, name: "Frozen ground turkey"), on_hand: 1, buffer_quantity: 2)
    towels = create(:stock_level, home: record, supply_item: create(:supply_item, owner: user, name: "Paper towels"), on_hand: 8, buffer_quantity: 6)
    other_home_soap = create(:stock_level, supply_item: create(:supply_item, name: "Dish soap"), on_hand: 0, buffer_quantity: 1)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get home_path(record)
    expect(response).to have_http_status(:ok)
    low_stock = response.parsed_body.css("[aria-labelledby='low-stock-levels-collection']")
    expect(low_stock.css("[id]").pluck("id")).to include(dom_id(milk, dom_id(record, :low_stock_levels)), dom_id(turkey, dom_id(record, :low_stock_levels)))
    expect(low_stock.css("[id]").pluck("id")).not_to include(dom_id(towels, dom_id(record, :low_stock_levels)), dom_id(other_home_soap, dom_id(record, :low_stock_levels)))
    expect(low_stock.text).to include("Whole milk", "Frozen ground turkey")
    expect(low_stock.text).not_to include("Paper towels", "Dish soap")
  end

  it "show lists low stock to a staff member of the home" do
    record = create(:home)
    caregiver = create(:membership, home: record, role: "caregiver").user
    create(:stock_level, home: record, supply_item: create(:supply_item, owner: record.owner, name: "Laundry detergent"), on_hand: 1, buffer_quantity: 1)
    post "/login", params: {email: caregiver.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get home_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[aria-labelledby='low-stock-levels-collection']").text).to include("Laundry detergent")
  end

  it "show says when nothing is low" do
    user = create(:user)
    record = create(:home, owner: user)
    create(:stock_level, home: record, on_hand: 5, buffer_quantity: 1)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get home_path(record)
    expect(response.parsed_body.css("[aria-labelledby='low-stock-levels-collection']").text).to include(I18n.t("homes.show.low_stock.empty"))
  end

  describe "home switcher" do
    it "lists only the homes a person owns or belongs to, marking the current one" do
      owner = create(:user, name: "Dana Okafor")
      maple = create(:home, owner:, name: "Maple House")
      birch = create(:home, owner:, name: "Birch House")
      create(:home, name: "Elm House")
      marcus = create(:membership, home: maple, role: "house_manager", user: create(:user, name: "Marcus Lee")).user
      create(:membership, home: birch, role: "caregiver", user: marcus)
      carlos = create(:membership, home: maple, role: "caregiver", user: create(:user, name: "Carlos Rivera")).user
      switcher = ->(page) { page.css("ul.home-switch").first.css("a").map { |link| [link.text, link["aria-current"]] } }

      post "/login", params: {email: marcus.email, password: "a sufficiently long password"}
      get home_path(maple)
      expect(switcher.call(response.parsed_body)).to eq([["Birch House", nil], ["Maple House", "true"]])
      expect(response.parsed_body.at_css(".home-sections").text).to include("Signed in as Marcus Lee · House Manager, Maple House")

      reset!
      post "/login", params: {email: carlos.email, password: "a sufficiently long password"}
      get home_path(maple)
      expect(switcher.call(response.parsed_body)).to eq([["Maple House", "true"]])
    end
  end

  describe "dashboard" do
    around do |example|
      travel_to(Time.zone.local(2026, 12, 7, 9, 0)) { example.run }
    end

    def maple_dashboard
      owner = create(:user, name: "Dana Okafor")
      maple = create(:home, owner:, name: "Maple House")
      marcus = create(:membership, home: maple, role: "house_manager", user: create(:user, name: "Marcus Lee")).user
      carlos = create(:membership, home: maple, role: "caregiver", user: create(:user, name: "Carlos Rivera")).user
      recipe = ->(name) { create(:recipe, created_by: owner, name:) }
      menu = create(:weekly_menu, home: maple, week_of: Date.new(2026, 12, 7))
      breakfast = create(:planned_meal, weekly_menu: menu, day: "monday", meal: "breakfast", main_recipe: recipe.call("Overnight oats"), alternative_recipe: recipe.call("Veggie scrambled eggs"))
      lunch = create(:planned_meal, weekly_menu: menu, day: "monday", meal: "lunch", main_recipe: recipe.call("Black bean and rice bowls"), alternative_recipe: recipe.call("Cheesy pasta bake"))
      dinner = create(:planned_meal, weekly_menu: menu, day: "monday", meal: "dinner", main_recipe: recipe.call("Turkey chili (Maple, mild)"), alternative_recipe: recipe.call("Cheesy pasta bake"))
      create(:planned_meal, weekly_menu: menu, day: "tuesday", meal: "breakfast", main_recipe: recipe.call("Tuesday eggs"), alternative_recipe: recipe.call("Tuesday oats"))
      create(:meal_service, planned_meal: lunch, served_by: carlos, served_at: Time.zone.local(2026, 12, 7, 12, 5), diners_main: 4, diners_alternative: 1)
      request = create(:menu_change_request, planned_meal: dinner, requested_by: carlos, reason: "Residents asked for a meatless dinner on Monday.", proposed_main_recipe: recipe.call("Black bean and rice bowls"))
      draft = create(:shopping_list, home: maple, week_of: Date.new(2026, 12, 7))
      approved = create(:shopping_list, home: maple, week_of: Date.new(2026, 11, 30))
      approved.approve!
      other_home_draft = create(:shopping_list, home: create(:home, owner:), week_of: Date.new(2026, 12, 7))
      create(:census_entry, home: maple, recorded_by: marcus, resident_count: 5, effective_on: Date.new(2026, 11, 1))
      {maple:, marcus:, carlos:, owner:, breakfast:, lunch:, dinner:, request:, draft:, approved:, other_home_draft:}
    end

    it "shows today's meals from the current weekly menu with Meal Served or the served state" do
      data = maple_dashboard
      post "/login", params: {email: data[:carlos].email, password: "a sufficiently long password"}
      get home_path(data[:maple])

      expect(response).to have_http_status(:ok)
      meals = response.parsed_body.css("[aria-labelledby='todays-meals-heading'] li.meal-row")
      expect(meals.map { |meal| meal.at_css(".meal-summary").text.squish }).to eq([
        "Breakfast Overnight oats Alternative: Veggie scrambled eggs",
        "Lunch Black bean and rice bowls Alternative: Cheesy pasta bake",
        "Dinner Turkey chili (Maple, mild) Alternative: Cheesy pasta bake 1 change request waiting"
      ])
      expect(meals[0].at_css("a[href='#{new_planned_meal_meal_service_path(data[:breakfast])}']")).to be_present
      expect(meals[1].text).to include("Served ✓ 12:05 PM by Carlos Rivera")
      expect(meals[1].at_css("a[href='#{new_planned_meal_meal_service_path(data[:lunch])}']")).to be_nil
      expect(response.parsed_body.text).to include("Monday, December 7, 2026", "5 residents")
    end

    it "follows New York's date: at 11:30 PM Sunday (04:30 UTC Monday) Monday's meals and buttons are not offered yet" do
      data = maple_dashboard
      post "/login", params: {email: data[:carlos].email, password: "a sufficiently long password"}
      travel_to(Time.utc(2026, 12, 7, 4, 30))
      get home_path(data[:maple])

      expect(response.parsed_body.css("[aria-labelledby='todays-meals-heading'] li.meal-row")).to be_empty
      expect(response.parsed_body.at_css("a[href='#{new_planned_meal_meal_service_path(data[:breakfast])}']")).to be_nil
      expect(response.parsed_body.text).to include("Sunday, December 6, 2026")
    end

    it "shows the House Manager what waits for approval at the home" do
      data = maple_dashboard
      post "/login", params: {email: data[:marcus].email, password: "a sufficiently long password"}
      get home_path(data[:maple])

      waiting = response.parsed_body.at_css("[aria-labelledby='waiting-for-approval-heading']")
      expect(waiting.css("li").pluck("id")).to eq([dom_id(data[:request], :waiting), dom_id(data[:draft], :waiting)])
      expect(waiting.at_css(".badge").text).to eq("2")
      expect(waiting.text.squish).to include("Monday dinner: Black bean and rice bowls as main", "Carlos Rivera · Residents asked for a meatless dinner on Monday.", "Shopping list for week of Dec 7")
    end

    it "shows the Owner the waiting items too" do
      data = maple_dashboard
      post "/login", params: {email: data[:owner].email, password: "a sufficiently long password"}
      get home_path(data[:maple])

      expect(response.parsed_body.css("[aria-labelledby='waiting-for-approval-heading'] li").size).to eq(2)
    end

    it "hides the approval panel from a caregiver" do
      data = maple_dashboard
      post "/login", params: {email: data[:carlos].email, password: "a sufficiently long password"}
      get home_path(data[:maple])

      expect(response.parsed_body.at_css("[aria-labelledby='waiting-for-approval-heading']")).to be_nil
      expect(response.parsed_body.css("[id]").pluck("id")).not_to include(dom_id(data[:draft], :waiting))
    end

    it "says when the week has no weekly menu" do
      user = create(:user)
      record = create(:home, owner: user)
      create(:weekly_menu, home: record, week_of: Date.new(2026, 11, 30))
      post "/login", params: {email: user.email, password: "a sufficiently long password"}
      get home_path(record)

      expect(response.parsed_body.at_css("[aria-labelledby='todays-meals-heading']").text).to include(I18n.t("homes.todays_meals.no_menu"))
    end

    it "opens the log form with the kind chosen from the quick actions" do
      user = create(:user)
      record = create(:home, owner: user)
      post "/login", params: {email: user.email, password: "a sufficiently long password"}
      get home_path(record)
      expect(response.parsed_body.at_css("a[href='#{new_home_inventory_log_path(record, kind: "received")}']").text).to eq("Log received")

      get new_home_inventory_log_path(record, kind: "received")
      expect(response.parsed_body.at_css("select[name='inventory_log[kind]'] option[selected]")["value"]).to eq("received")
    end
  end
end
