require "rails_helper"

RSpec.describe "Home usage and receipts", type: :request do
  it "new accepts a permitted new-record request" do
    user = create(:user)
    parent_record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get new_home_inventory_log_path(parent_record)
    expect(response).to have_http_status(:ok)
  end

  it "new prevents a guest from accessing protected records" do
    parent_record = create(:home)
    get new_home_inventory_log_path(parent_record)
    expect(response).to redirect_to("/login")
  end

  it "new prevents another account from accessing protected records" do
    user = create(:user)
    owner = create(:user)
    parent_record = create(:home, owner: owner)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get new_home_inventory_log_path(parent_record)
    expect(response).to have_http_status(:not_found)
  end

  it "new_supply_item_options lists the supply items whose name contains the search, ignoring case" do
    user = create(:user)
    parent_record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    matching = create(:supply_item, owner: user, name: "name_updated")
    create(:supply_item, owner: user, name: "name")
    get new_home_inventory_log_supply_item_options_path(parent_record), params: {q: matching.name.upcase}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([{"label" => matching.name, "value" => matching.id}])
  end

  it "new_supply_item_options lists at most 20 supply items" do
    user = create(:user)
    parent_record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    21.times do
      create(:supply_item, owner: user)
    end
    get new_home_inventory_log_supply_item_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.length).to eq(20)
  end

  it "new_supply_item_options matches % and _ in the search literally" do
    user = create(:user)
    parent_record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    create(:supply_item, owner: user, name: "name_updated")
    get new_home_inventory_log_supply_item_options_path(parent_record), params: {q: "%_"}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([])
  end

  it "new_supply_item_options ignores a NUL byte in the search" do
    user = create(:user)
    parent_record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    matching = create(:supply_item, owner: user, name: "name_updated")
    get new_home_inventory_log_supply_item_options_path(parent_record), params: {q: "#{matching.name}\u0000"}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("value")).to include(matching.id)
  end

  it "new_supply_item_options never lists another account's supply items" do
    user = create(:user)
    parent_record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    accessible = create(:supply_item, owner: user)
    other_user = create(:user)
    inaccessible = create(:supply_item, owner: other_user)
    get new_home_inventory_log_supply_item_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:ok)
    values = response.parsed_body.pluck("value")
    expect(values).to include(accessible.id)
    expect(values).not_to include(inaccessible.id)
  end

  it "new_supply_item_options refuses a signed-out request" do
    parent_record = create(:home)
    get new_home_inventory_log_supply_item_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  it "new_supply_item_options refuses another account's parent" do
    user = create(:user)
    owner = create(:user)
    parent_record = create(:home, owner: owner)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get new_home_inventory_log_supply_item_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  def sign_in(user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
  end

  it "create of a used log lowers the home's on hand" do
    home = create(:home)
    caregiver = create(:membership, home: home, role: "caregiver").user
    oats = create(:supply_item, owner: home.owner, name: "Rolled oats")
    stock_level = create(:stock_level, home: home, supply_item: oats, on_hand: 3)
    sign_in(caregiver)
    expect {
      post home_inventory_logs_path(home), params: {inventory_log: {supply_item_id: oats.id, kind: "used", quantity: "1.5", logged_on: "2026-12-07"}}
    }.to change(InventoryLog, :count).by(1)
    expect(response).to redirect_to(home_inventory_logs_path(home))
    expect(stock_level.reload.on_hand).to eq(BigDecimal("1.5"))
  end

  it "create of a received log raises the home's on hand" do
    user = create(:user)
    home = create(:home, owner: user)
    milk = create(:supply_item, owner: user, name: "Whole milk")
    stock_level = create(:stock_level, home: home, supply_item: milk, on_hand: 1)
    sign_in(user)
    post home_inventory_logs_path(home), params: {inventory_log: {supply_item_id: milk.id, kind: "received", quantity: "2", cost: "7.98", logged_on: "2026-11-25"}}
    expect(response).to redirect_to(home_inventory_logs_path(home))
    expect(stock_level.reload.on_hand).to eq(3)
  end

  it "create of a received log for an item with no stock level creates one" do
    user = create(:user)
    home = create(:home, owner: user)
    waffles = create(:supply_item, owner: user, name: "Frozen whole grain waffles")
    sign_in(user)
    post home_inventory_logs_path(home), params: {inventory_log: {supply_item_id: waffles.id, kind: "received", quantity: "1", logged_on: "2026-12-07"}}
    expect(response).to redirect_to(home_inventory_logs_path(home))
    expect(StockLevel.find_by!(home: home, supply_item: waffles)).to have_attributes(on_hand: 1, buffer_quantity: 0, pack_size: 1)
  end

  it "create refuses a used log larger than on hand with an error on quantity" do
    user = create(:user)
    home = create(:home, owner: user)
    oats = create(:supply_item, owner: user, name: "Rolled oats")
    stock_level = create(:stock_level, home: home, supply_item: oats, on_hand: 3)
    sign_in(user)
    expect {
      post home_inventory_logs_path(home), params: {inventory_log: {supply_item_id: oats.id, kind: "used", quantity: "4", logged_on: "2026-12-07"}}
    }.not_to change(InventoryLog, :count)
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body.text).to include("Quantity is more than the 3 on hand")
    expect(stock_level.reload.on_hand).to eq(3)
  end
end
