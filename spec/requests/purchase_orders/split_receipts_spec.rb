require "rails_helper"

RSpec.describe "Split Receipt flow", type: :request do
  include ActionView::RecordIdentifier

  def sign_in(user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
  end

  def caregiver_of(home)
    create(:membership, home:, role: "caregiver").user
  end

  def checklist(scenario, entries)
    {split_receipt: {lines: entries.to_h { |key, values| [scenario.lines.fetch(key).id, values] }}}
  end

  it "lists the still-pending lines unchecked with their remaining quantity" do
    scenario = birch_order(rice_received: 10)
    sign_in caregiver_of(scenario.home)

    get new_purchase_order_split_receipt_path(scenario.purchase_order)

    expect(response).to have_http_status(:ok)
    page = response.parsed_body
    expect(page.at_css("h1").text).to eq("Split receipt · Birch House, week of Dec 7")
    soap = page.at_css("##{dom_id(scenario.lines[:dish_soap], :split)}")
    expect(soap.at_css("input[type=checkbox]")["checked"]).to be_nil
    expect(soap.at_css("input[name$='[quantity]']")["value"]).to eq("2")
    expect(soap.text.squish).to include("of 2 bottle remaining")
    expect(page.at_css("##{dom_id(scenario.lines[:rice], :split)}")).to be_nil
    expect(page.text).to include("Already received: Long-grain rice 10 lb.")
  end

  it "logs rice 10 only, raising on hand 5 → 15, and leaves the order Partially received" do
    scenario = birch_order
    sign_in caregiver_of(scenario.home)

    post purchase_order_split_receipt_path(scenario.purchase_order), params: checklist(scenario,
      rice: {received: "1", quantity: "10", cost: "12.49"}, dish_soap: {received: "0", quantity: "2", cost: ""})

    expect(response).to redirect_to(purchase_order_path(scenario.purchase_order))
    expect(flash[:success]).to eq("Logged 1 item received for week of Dec 7.")
    log = scenario.purchase_order.receipt_logs.sole
    expect(log).to have_attributes(supply_item: scenario.items[:rice], quantity: 10, cost: BigDecimal("12.49"))
    expect(scenario.stock[:rice].reload.on_hand).to eq(15)
    expect(scenario.purchase_order.reload.status).to eq("partially_received")
    follow_redirect!
    expect(response.parsed_body.text.squish).to include("Partially received · 1 of 2 items received (Long-grain rice)")
  end

  it "then dish soap 1 keeps it Partially received with 1 bottle pending" do
    scenario = birch_order(rice_received: 10)
    sign_in caregiver_of(scenario.home)

    post purchase_order_split_receipt_path(scenario.purchase_order), params: checklist(scenario, dish_soap: {received: "1", quantity: "1"})

    expect(scenario.lines[:dish_soap].reload.received_quantity).to eq(1)
    expect(scenario.purchase_order.reload.status).to eq("partially_received")
    get new_purchase_order_split_receipt_path(scenario.purchase_order)
    expect(response.parsed_body.at_css("##{dom_id(scenario.lines[:dish_soap], :split)} input[name$='[quantity]']")["value"]).to eq("1")
  end

  it "marks the order Received when nothing remains pending" do
    scenario = birch_order(rice_received: 10)
    sign_in caregiver_of(scenario.home)

    post purchase_order_split_receipt_path(scenario.purchase_order), params: checklist(scenario, dish_soap: {received: "1", quantity: "2"})

    expect(scenario.purchase_order.reload.status).to eq("received")
  end

  it "refuses an empty checklist with Check at least one item and saves nothing" do
    scenario = birch_order
    sign_in caregiver_of(scenario.home)

    expect {
      post purchase_order_split_receipt_path(scenario.purchase_order), params: checklist(scenario,
        rice: {received: "0", quantity: "10"}, dish_soap: {received: "0", quantity: "2"})
    }.not_to change(InventoryLog, :count)

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body.at_css("#split_receipt_errors").text).to include("Check at least one item")
    expect(scenario.purchase_order.reload.status).to eq("placed")
  end

  it "keeps an invalid checked quantity on the checklist with its error and the entered values" do
    scenario = birch_order
    sign_in caregiver_of(scenario.home)

    post purchase_order_split_receipt_path(scenario.purchase_order), params: checklist(scenario,
      rice: {received: "1", quantity: "0"}, dish_soap: {received: "1", quantity: "2", cost: "3.50"})

    expect(response).to have_http_status(:unprocessable_content)
    page = response.parsed_body
    rice = page.at_css("##{dom_id(scenario.lines[:rice], :split)}")
    expect(rice.text).to include("Long-grain rice: Quantity must be greater than 0")
    expect(rice.at_css("input[type=checkbox]")["checked"]).to be_present
    expect(page.at_css("##{dom_id(scenario.lines[:dish_soap], :split)} input[name$='[cost]']")["value"]).to eq("3.50")
    expect(InventoryLog.count).to eq(0)
  end

  it "accepts 12 rice for 10 ordered and shows 12 of 10 received (+2 extra)" do
    scenario = birch_order
    sign_in caregiver_of(scenario.home)

    post purchase_order_split_receipt_path(scenario.purchase_order), params: checklist(scenario, rice: {received: "1", quantity: "12"})
    follow_redirect!

    expect(scenario.stock[:rice].reload.on_hand).to eq(17)
    expect(scenario.lines[:rice].reload.received_quantity).to eq(12)
    expect(response.parsed_body.at_css("##{dom_id(scenario.lines[:rice], :order)}").text.squish).to include("12 of 10 received (+2 extra)", "Received")
  end

  it "refuses a line that is not on this order" do
    scenario = birch_order
    other = create(:shopping_list_line)
    sign_in caregiver_of(scenario.home)

    post purchase_order_split_receipt_path(scenario.purchase_order), params: {split_receipt: {lines: {other.id => {received: "1", quantity: "1"}}}}

    expect(response).to have_http_status(:not_found)
  end

  it "refuses a Received order" do
    scenario = birch_order
    scenario.purchase_order.receive!
    sign_in scenario.owner

    get new_purchase_order_split_receipt_path(scenario.purchase_order)

    expect(response).to redirect_to(purchase_order_path(scenario.purchase_order))
    expect(flash[:alert]).to be_present
  end

  it "refuses someone who is not staff of the home and a guest" do
    scenario = birch_order
    post purchase_order_split_receipt_path(scenario.purchase_order), params: checklist(scenario, rice: {received: "1", quantity: "10"})
    expect(response).to redirect_to("/login")

    sign_in create(:user)
    post purchase_order_split_receipt_path(scenario.purchase_order), params: checklist(scenario, rice: {received: "1", quantity: "10"})
    expect(response).to have_http_status(:not_found)
    expect(InventoryLog.count).to eq(0)
  end
end
