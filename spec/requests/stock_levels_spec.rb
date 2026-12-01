require "rails_helper"

RSpec.describe "StockLevel", type: :request do
  include ActionView::RecordIdentifier

  it "index lists accessible records" do
    user = create(:user)
    descriptor_record = create(:supply_item, owner: user)
    related_home = create(:home, owner: user)
    record = create(:stock_level, home: related_home, supply_item: descriptor_record)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get stock_levels_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.supply_item.name)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record, :list))
  end

  it "index prevents a guest from accessing protected records" do
    get stock_levels_path
    expect(response).to redirect_to("/login")
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(stock_levels_path)
  end

  it "index prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:stock_level, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get stock_levels_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).not_to include(dom_id(record, :list))
  end

  it "show shows the requested record" do
    user = create(:user)
    descriptor_record = create(:supply_item, owner: user)
    related_home = create(:home, owner: user)
    record = create(:stock_level, home: related_home, supply_item: descriptor_record)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get stock_level_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.supply_item.name)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record))
  end

  it "show prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:stock_level, home: related_home)
    get stock_level_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(stock_level_path(record))
  end

  it "show prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:stock_level, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get stock_level_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "edit accepts a permitted edit request" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:stock_level, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_stock_level_path(record)
    expect(response).to have_http_status(:ok)
  end

  it "edit prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:stock_level, home: related_home)
    get edit_stock_level_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(edit_stock_level_path(record))
  end

  it "edit prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:stock_level, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_stock_level_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "update persists the submitted changes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:stock_level, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    on_hand_value = BigDecimal("2.0")
    buffer_quantity_value = BigDecimal("2.0")
    pack_size_value = BigDecimal("2.0")
    minimum_order_quantity_value = BigDecimal("2.0")
    expected_weekly_usage_value = BigDecimal("2.0")
    expect(record.on_hand).not_to eq(on_hand_value)
    patch stock_level_path(record), params: {stock_level: {on_hand: on_hand_value, buffer_quantity: buffer_quantity_value, pack_size: pack_size_value, minimum_order_quantity: minimum_order_quantity_value, expected_weekly_usage: expected_weekly_usage_value}}
    record.reload
    expect(response).to have_http_status(:redirect)
    expect(response.location).to be_present
    expect(record.on_hand).to eq(on_hand_value)
    expect(record.buffer_quantity).to eq(buffer_quantity_value)
    expect(record.pack_size).to eq(pack_size_value)
    expect(record.minimum_order_quantity).to eq(minimum_order_quantity_value)
    expect(record.expected_weekly_usage).to eq(expected_weekly_usage_value)
  end

  it "update rejects a missing on_hand without persisting changes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:stock_level, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    buffer_quantity_value = BigDecimal("2.0")
    pack_size_value = BigDecimal("2.0")
    minimum_order_quantity_value = BigDecimal("2.0")
    expected_weekly_usage_value = BigDecimal("2.0")
    original_attributes = record.attributes
    patch stock_level_path(record), params: {stock_level: {buffer_quantity: buffer_quantity_value, pack_size: pack_size_value, minimum_order_quantity: minimum_order_quantity_value, expected_weekly_usage: expected_weekly_usage_value, on_hand: nil}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "update prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:stock_level, home: related_home)
    on_hand_value = BigDecimal("2.0")
    buffer_quantity_value = BigDecimal("2.0")
    pack_size_value = BigDecimal("2.0")
    minimum_order_quantity_value = BigDecimal("2.0")
    expected_weekly_usage_value = BigDecimal("2.0")
    original_attributes = record.attributes
    patch stock_level_path(record), params: {stock_level: {on_hand: on_hand_value, buffer_quantity: buffer_quantity_value, pack_size: pack_size_value, minimum_order_quantity: minimum_order_quantity_value, expected_weekly_usage: expected_weekly_usage_value}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to redirect_to("/login")
  end

  it "update prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:stock_level, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    on_hand_value = BigDecimal("2.0")
    buffer_quantity_value = BigDecimal("2.0")
    pack_size_value = BigDecimal("2.0")
    minimum_order_quantity_value = BigDecimal("2.0")
    expected_weekly_usage_value = BigDecimal("2.0")
    original_attributes = record.attributes
    patch stock_level_path(record), params: {stock_level: {on_hand: on_hand_value, buffer_quantity: buffer_quantity_value, pack_size: pack_size_value, minimum_order_quantity: minimum_order_quantity_value, expected_weekly_usage: expected_weekly_usage_value}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:not_found)
  end

  it "destroy removes the requested record" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:stock_level, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete stock_level_path(record)
    }.to change { StockLevel.exists?(record.id) }.from(true).to(false)
    expect(response).to have_http_status(:redirect)
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "destroy prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:stock_level, home: related_home)
    expect {
      delete stock_level_path(record)
    }.not_to change { StockLevel.exists?(record.id) }
    expect(response).to redirect_to("/login")
  end

  it "destroy prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:stock_level, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete stock_level_path(record)
    }.not_to change { StockLevel.exists?(record.id) }
    expect(response).to have_http_status(:not_found)
  end
end
