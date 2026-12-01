require "rails_helper"

RSpec.describe "Home stock and ordering rules", type: :request do
  it "new prevents a guest from accessing protected records" do
    parent_record = create(:home)
    get new_home_stock_level_path(parent_record)
    expect(response).to redirect_to("/login")
  end

  it "create prevents a guest from accessing protected records" do
    parent_record = create(:home)
    submitted_values = {supply_item_id: create(:supply_item).id, on_hand: BigDecimal("1.0")}
    expect {
      post home_stock_levels_path(parent_record), params: {stock_level: submitted_values}
    }.not_to change(StockLevel, :count)
    expect(response).to redirect_to("/login")
  end

  it "new_supply_item_options refuses a signed-out request" do
    parent_record = create(:home)
    get new_home_stock_level_supply_item_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  def sign_in(user)
    reset!
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
  end

  it "new accepts a permitted new-record request" do
    user = create(:user)
    parent_record = create(:home, owner: user)
    sign_in user
    get new_home_stock_level_path(parent_record)
    expect(response).to have_http_status(:ok)
  end

  it "new prevents another account from accessing protected records" do
    parent_record = create(:home)
    sign_in create(:user)
    get new_home_stock_level_path(parent_record)
    expect(response).to have_http_status(:not_found)
    caregiver = create(:membership, home: parent_record, role: "caregiver").user
    sign_in caregiver
    get new_home_stock_level_path(parent_record)
    expect(response).to have_http_status(:forbidden)
  end

  it "create persists the submitted values" do
    home = create(:home)
    marcus = create(:membership, home:, role: "house_manager").user
    waffles = create(:supply_item, owner: home.owner, name: "Frozen whole grain waffles")
    sign_in marcus
    expect {
      post home_stock_levels_path(home), params: {stock_level: {supply_item_id: waffles.id, on_hand: "0"}}
    }.to change(StockLevel, :count).by(1)
    expect(response).to redirect_to(home_stock_levels_path(home))
    expect(StockLevel.find_by!(home:, supply_item: waffles)).to have_attributes(on_hand: 0, buffer_quantity: 0, pack_size: 1, minimum_order_quantity: nil, expected_weekly_usage: nil)
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "create prevents another account from accessing protected records" do
    home = create(:home)
    item = create(:supply_item, owner: home.owner)
    sign_in create(:user)
    expect {
      post home_stock_levels_path(home), params: {stock_level: {supply_item_id: item.id, on_hand: "1"}}
    }.not_to change(StockLevel, :count)
    expect(response).to have_http_status(:not_found)

    sign_in create(:membership, home:, role: "caregiver").user
    expect {
      post home_stock_levels_path(home), params: {stock_level: {supply_item_id: item.id, on_hand: "1"}}
    }.not_to change(StockLevel, :count)
    expect(response).to have_http_status(:forbidden)
  end

  it "create rejects a missing supply_item without persisting changes" do
    user = create(:user)
    home = create(:home, owner: user)
    sign_in user
    expect {
      post home_stock_levels_path(home), params: {stock_level: {supply_item_id: "", on_hand: "1"}}
    }.not_to change(StockLevel, :count)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "index lists accessible records" do
    user = create(:user)
    home = create(:home, owner: user)
    stock_level = create(:stock_level, home:, supply_item: create(:supply_item, owner: user, name: "Rolled oats"))
    other = create(:stock_level)
    sign_in user
    get home_stock_levels_path(home)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.at_css("#inventory_stock_level_#{stock_level.id}")).to be_present
    expect(response.parsed_body.at_css("#inventory_stock_level_#{other.id}")).to be_nil
    get home_path(home)
    expect(response.parsed_body.text).to include("Rolled oats")
  end

  describe "new_supply_item_options" do
    def options_for(user, home, query)
      sign_in user
      get new_home_stock_level_supply_item_options_path(home), params: {q: query}
      expect(response).to have_http_status(:ok)
      response.parsed_body
    end

    it "lists the supply items whose name contains the search, ignoring case" do
      user = create(:user)
      home = create(:home, owner: user)
      matching = create(:supply_item, owner: user, name: "name_updated")
      create(:supply_item, owner: user, name: "name")
      expect(options_for(user, home, matching.name.upcase)).to eq([{"label" => matching.name, "value" => matching.id}])
    end

    it "lists at most 20 supply items" do
      user = create(:user)
      home = create(:home, owner: user)
      21.times { create(:supply_item, owner: user) }
      expect(options_for(user, home, "").length).to eq(20)
    end

    it "matches % and _ in the search literally" do
      user = create(:user)
      home = create(:home, owner: user)
      create(:supply_item, owner: user, name: "name_updated")
      expect(options_for(user, home, "%_")).to eq([])
    end

    it "ignores a NUL byte in the search" do
      user = create(:user)
      home = create(:home, owner: user)
      matching = create(:supply_item, owner: user, name: "name_updated")
      expect(options_for(user, home, "#{matching.name}\u0000").pluck("value")).to include(matching.id)
    end

    it "never lists another account's supply items" do
      user = create(:user)
      home = create(:home, owner: user)
      accessible = create(:supply_item, owner: user)
      inaccessible = create(:supply_item)
      values = options_for(user, home, "").pluck("value")
      expect(values).to include(accessible.id)
      expect(values).not_to include(inaccessible.id)
    end

    it "refuses another account's parent" do
      home = create(:home)
      sign_in create(:user)
      get new_home_stock_level_supply_item_options_path(home), params: {q: ""}
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "inventory page" do
    def maple_inventory
      owner = create(:user, name: "Dana Okafor")
      home = create(:home, owner:, name: "Maple House")
      item = ->(name, unit, storage_type) { create(:supply_item, owner:, name:, unit:, storage_type:) }
      stock = {
        oats: create(:stock_level, home:, supply_item: item.call("Rolled oats", "lb", "pantry"), on_hand: 3, buffer_quantity: 2),
        milk: create(:stock_level, home:, supply_item: item.call("Whole milk", "gallon", "refrigerated"), on_hand: 1, buffer_quantity: 1),
        turkey: create(:stock_level, home:, supply_item: item.call("Frozen ground turkey", "lb", "frozen"), on_hand: 1, buffer_quantity: 2),
        detergent: create(:stock_level, home:, supply_item: item.call("Laundry detergent", "bottle", "household"), on_hand: 1, buffer_quantity: 1),
        beans: create(:stock_level, home:, supply_item: item.call("Canned black beans", "can", "pantry"), on_hand: 10, buffer_quantity: 3)
      }
      waffles = item.call("Frozen whole grain waffles", "box", "frozen")
      marcus = create(:membership, home:, role: "house_manager", user: create(:user, name: "Marcus Lee")).user
      carlos = create(:membership, home:, role: "caregiver", user: create(:user, name: "Carlos Rivera")).user
      {owner:, home:, stock:, waffles:, marcus:, carlos:}
    end

    def groups(page)
      page.css("section[aria-labelledby^='storage-']").map do |group|
        [group.at_css("h2").text, group.css("li").map { |row| row.at_css(".ledger-what").text.squish }]
      end
    end

    it "groups the home's items by storage type with on hand, buffer, and Low badges" do
      data = maple_inventory
      sign_in data[:marcus]

      get home_stock_levels_path(data[:home])

      page = response.parsed_body
      expect(page.at_css("h1").text).to eq("Maple House inventory")
      expect(groups(page)).to eq([
        ["Pantry", ["Canned black beans", "Rolled oats"]],
        ["Refrigerated", ["Whole milk Low"]],
        ["Frozen", ["Frozen ground turkey Low"]],
        ["Household supplies", ["Laundry detergent Low"]]
      ])
      oats = page.at_css("#inventory_stock_level_#{data[:stock][:oats].id}")
      expect(oats.at_css(".ledger-nums").text.squish).to eq("On hand 3 lb Buffer 2")
    end

    it "opens the log form from a row with the item and kind chosen" do
      data = maple_inventory
      sign_in data[:carlos]
      get home_stock_levels_path(data[:home])
      oats = response.parsed_body.at_css("#inventory_stock_level_#{data[:stock][:oats].id}")
      log_usage = oats.css("a").find { |link| link.text.squish.start_with?("Log usage") }["href"]
      expect(log_usage).to eq(new_home_inventory_log_path(data[:home], kind: "used", supply_item_id: data[:stock][:oats].supply_item_id))

      get log_usage
      form = response.parsed_body
      expect(form.at_css("select[name='inventory_log[kind]'] option[selected]")["value"]).to eq("used")
      expect(form.at_css("select[name='inventory_log[supply_item_id]'] option[selected]").text).to eq("Rolled oats")
    end

    it "offers Add item (catalog items not yet stocked) and Remove to the House Manager, not to a Caregiver" do
      data = maple_inventory
      sign_in data[:marcus]
      get home_stock_levels_path(data[:home])
      page = response.parsed_body
      expect(page.css("#add-item select[name='stock_level[supply_item_id]'] option").map(&:text).compact_blank).to eq(["Frozen whole grain waffles"])
      expect(page.css("form[action='#{stock_level_path(data[:stock][:oats])}']")).to be_present

      sign_in data[:carlos]
      get home_stock_levels_path(data[:home])
      page = response.parsed_body
      expect(page.at_css("#add-item")).to be_nil
      expect(page.text).not_to include("Remove")
      expect(page.css("a").map(&:text).grep(/Log usage/).size).to eq(5)
    end

    it "Marcus adds Frozen whole grain waffles with on hand 0, and removing an item keeps its logs" do
      data = maple_inventory
      log = create(:inventory_log, home: data[:home], supply_item: data[:stock][:oats].supply_item, kind: "used", quantity: 1, logged_by: data[:marcus])
      sign_in data[:marcus]

      post home_stock_levels_path(data[:home]), params: {stock_level: {supply_item_id: data[:waffles].id, on_hand: "0"}}
      expect(response).to redirect_to(home_stock_levels_path(data[:home]))
      expect(StockLevel.find_by!(home: data[:home], supply_item: data[:waffles]).on_hand).to eq(0)

      expect { delete stock_level_path(data[:stock][:oats]) }.to change(StockLevel, :count).by(-1)
      expect(response).to redirect_to(home_stock_levels_path(data[:home]))
      expect(InventoryLog.exists?(log.id)).to be(true)
    end

    it "refuses Remove to a Caregiver" do
      data = maple_inventory
      sign_in data[:carlos]
      expect { delete stock_level_path(data[:stock][:oats]) }.not_to change(StockLevel, :count)
      expect(response).to have_http_status(:not_found)
    end
  end
end
