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
end
