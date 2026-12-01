require "rails_helper"

RSpec.describe "InventoryLog", type: :request do
  include ActionView::RecordIdentifier

  it "index lists accessible records" do
    user = create(:user)
    descriptor_record = create(:supply_item, owner: user)
    related_home = create(:home, owner: user)
    record = create(:inventory_log, home: related_home, supply_item: descriptor_record)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get inventory_logs_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.supply_item.name)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record, :list))
  end

  it "index prevents a guest from accessing protected records" do
    get inventory_logs_path
    expect(response).to redirect_to("/login")
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(inventory_logs_path)
  end

  it "index prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:inventory_log, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get inventory_logs_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).not_to include(dom_id(record, :list))
  end

  it "show shows the requested record" do
    user = create(:user)
    descriptor_record = create(:supply_item, owner: user)
    related_home = create(:home, owner: user)
    record = create(:inventory_log, home: related_home, supply_item: descriptor_record)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get inventory_log_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.supply_item.name)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record))
  end

  it "show prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:inventory_log, home: related_home)
    get inventory_log_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(inventory_log_path(record))
  end

  it "show prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:inventory_log, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get inventory_log_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "edit accepts a permitted edit request" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:inventory_log, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_inventory_log_path(record)
    expect(response).to have_http_status(:ok)
  end

  it "edit prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:inventory_log, home: related_home)
    get edit_inventory_log_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(edit_inventory_log_path(record))
  end

  it "edit prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:inventory_log, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_inventory_log_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "update persists the submitted changes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:inventory_log, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    kind_value = "received"
    quantity_value = BigDecimal("2.0")
    cost_value = BigDecimal("11.5")
    logged_on_value = Date.new(2000, 1, 2, Date::GREGORIAN)
    note_value = "note_updated"
    expect(record.kind).not_to eq(kind_value)
    patch inventory_log_path(record), params: {inventory_log: {kind: kind_value, quantity: quantity_value, cost: cost_value, logged_on: logged_on_value, note: note_value}}
    record.reload
    expect(response).to have_http_status(:redirect)
    expect(response.location).to be_present
    expect(record.kind).to eq(kind_value)
    expect(record.quantity).to eq(quantity_value)
    expect(record.cost).to eq(cost_value)
    expect(record.logged_on).to eq(logged_on_value)
    expect(record.note).to eq(note_value)
  end

  it "update prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:inventory_log, home: related_home)
    kind_value = "received"
    quantity_value = BigDecimal("2.0")
    cost_value = BigDecimal("11.5")
    logged_on_value = Date.new(2000, 1, 2, Date::GREGORIAN)
    note_value = "note_updated"
    original_attributes = record.attributes
    patch inventory_log_path(record), params: {inventory_log: {kind: kind_value, quantity: quantity_value, cost: cost_value, logged_on: logged_on_value, note: note_value}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to redirect_to("/login")
  end

  it "update prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:inventory_log, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    kind_value = "received"
    quantity_value = BigDecimal("2.0")
    cost_value = BigDecimal("11.5")
    logged_on_value = Date.new(2000, 1, 2, Date::GREGORIAN)
    note_value = "note_updated"
    original_attributes = record.attributes
    patch inventory_log_path(record), params: {inventory_log: {kind: kind_value, quantity: quantity_value, cost: cost_value, logged_on: logged_on_value, note: note_value}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:not_found)
  end

  it "destroy removes the requested record" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:inventory_log, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete inventory_log_path(record)
    }.to change { InventoryLog.exists?(record.id) }.from(true).to(false)
    expect(response).to have_http_status(:redirect)
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "destroy prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:inventory_log, home: related_home)
    expect {
      delete inventory_log_path(record)
    }.not_to change { InventoryLog.exists?(record.id) }
    expect(response).to redirect_to("/login")
  end

  it "destroy prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:inventory_log, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete inventory_log_path(record)
    }.not_to change { InventoryLog.exists?(record.id) }
    expect(response).to have_http_status(:not_found)
  end

  it "update by the Owner adjusts on hand by the difference" do
    user = create(:user)
    home = create(:home, owner: user)
    oats = create(:supply_item, owner: user)
    stock_level = create(:stock_level, home: home, supply_item: oats, on_hand: 3)
    record = create(:inventory_log, home: home, supply_item: oats, kind: "used", quantity: 1)
    expect(stock_level.reload.on_hand).to eq(2)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    patch inventory_log_path(record), params: {inventory_log: {quantity: "1.5"}}
    expect(response).to redirect_to(inventory_log_path(record))
    expect(stock_level.reload.on_hand).to eq(BigDecimal("1.5"))
  end

  it "update refuses a used quantity larger than on hand" do
    user = create(:user)
    home = create(:home, owner: user)
    oats = create(:supply_item, owner: user)
    stock_level = create(:stock_level, home: home, supply_item: oats, on_hand: 3)
    record = create(:inventory_log, home: home, supply_item: oats, kind: "used", quantity: 1)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    patch inventory_log_path(record), params: {inventory_log: {quantity: "5"}}
    expect(response).to have_http_status(:unprocessable_content)
    expect(record.reload.quantity).to eq(1)
    expect(stock_level.reload.on_hand).to eq(2)
  end

  it "update by a staff member is refused and leaves on hand unchanged" do
    home = create(:home)
    house_manager = create(:membership, home: home, role: "house_manager").user
    stock_level = create(:stock_level, home: home, on_hand: 3)
    record = create(:inventory_log, home: home, supply_item: stock_level.supply_item, kind: "used", quantity: 1)
    post "/login", params: {email: house_manager.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    patch inventory_log_path(record), params: {inventory_log: {quantity: "2"}}
    expect(response).to have_http_status(:not_found)
    expect(stock_level.reload.on_hand).to eq(2)
  end

  it "destroy by the Owner reverses the log's effect on hand" do
    user = create(:user)
    home = create(:home, owner: user)
    stock_level = create(:stock_level, home: home, on_hand: 3)
    record = create(:inventory_log, home: home, supply_item: stock_level.supply_item, kind: "used", quantity: "1.5")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    delete inventory_log_path(record)
    expect(response).to redirect_to(inventory_logs_path)
    expect(stock_level.reload.on_hand).to eq(3)
  end

  it "destroy refuses a received log whose quantity has since been used" do
    user = create(:user)
    home = create(:home, owner: user)
    stock_level = create(:stock_level, home: home, on_hand: 0)
    record = create(:inventory_log, home: home, supply_item: stock_level.supply_item, kind: "received", quantity: 2)
    create(:inventory_log, home: home, supply_item: stock_level.supply_item, kind: "used", quantity: "1.5")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete inventory_log_path(record)
    }.not_to change(InventoryLog, :count)
    expect(response).to redirect_to(inventory_log_path(record))
    expect(flash[:alert]).to include("Quantity is more than the 0.5 on hand")
    expect(stock_level.reload.on_hand).to eq(BigDecimal("0.5"))
  end
end
