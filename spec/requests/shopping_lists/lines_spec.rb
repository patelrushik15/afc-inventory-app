require "rails_helper"

RSpec.describe "Shopping list items to order", type: :request do
  it "new prevents a guest from accessing protected records" do
    parent_record = create(:shopping_list)
    get new_shopping_list_line_path(parent_record)
    expect(response).to redirect_to("/login")
  end

  it "create prevents a guest from accessing protected records" do
    parent_record = create(:shopping_list)
    submitted_values = {supply_item_id: create(:supply_item).id, quantity_needed: BigDecimal("1.0"), on_hand_at_generation: BigDecimal("1.0"), packs_to_order: 1, order_quantity: BigDecimal("1.0")}
    expect {
      post shopping_list_lines_path(parent_record), params: {shopping_list_line: submitted_values}
    }.not_to change(ShoppingListLine, :count)
    expect(response).to redirect_to("/login")
  end

  it "new_supply_item_options refuses a signed-out request" do
    parent_record = create(:shopping_list)
    get new_shopping_list_line_supply_item_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end
end
