require "rails_helper"

RSpec.describe "Order Received flow", type: :request do
  around do |example|
    travel_to(Time.zone.local(2026, 12, 3, 9)) { example.run }
  end

  def sign_in(user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
  end

  def caregiver_of(home)
    create(:membership, home:, role: "caregiver", user: create(:user, name: "Marcus Lee")).user
  end

  def logged(purchase_order)
    purchase_order.receipt_logs.preload(:supply_item).to_h { |log| [log.supply_item.name, [log.quantity, log.cost]] }
  end

  it "confirms the remaining items before logging anything" do
    scenario = birch_order(rice_received: 10)
    sign_in caregiver_of(scenario.home)

    expect {
      get new_purchase_order_receipt_path(scenario.purchase_order)
    }.not_to change(InventoryLog, :count)

    expect(response).to have_http_status(:ok)
    page = response.parsed_body
    expect(page.at_css("h1").text.squish).to eq("Log receipt of Order for week of Dec 7 — 1 remaining item?")
    expect(page.css(".receipt-rows li").map { |row| row.text.squish }).to eq(["Dish soap 2 bottle"])
    expect(page.text).to include("Birch House · Long-grain rice was already received.")
    expect(page.css("form[action='#{purchase_order_receipt_path(scenario.purchase_order)}'] button").text).to include("Log Receipt")
  end

  it "Log Receipt logs the remaining dish soap 2, raises on hand 0 → 2, and marks the order Received" do
    scenario = birch_order(rice_received: 10)
    marcus = caregiver_of(scenario.home)
    sign_in marcus

    post purchase_order_receipt_path(scenario.purchase_order)

    expect(response).to redirect_to(purchase_order_path(scenario.purchase_order))
    expect(flash[:success]).to eq("Logged 1 item received. Order for week of Dec 7 marked received.")
    expect(logged(scenario.purchase_order)).to eq("Dish soap" => [2, nil])
    expect(scenario.purchase_order.receipt_logs.sole.logged_by).to eq(marcus)
    expect(scenario.stock[:dish_soap].reload.on_hand).to eq(2)
    expect(scenario.purchase_order.reload.status).to eq("received")
    follow_redirect!
    expect(response.parsed_body.at_css("a[href='#{new_purchase_order_receipt_path(scenario.purchase_order)}']")).to be_nil
  end

  it "Edit lists the remaining rows with quantity and cost inputs and the catalog to add from" do
    scenario = birch_order(rice_received: 10)
    sign_in caregiver_of(scenario.home)

    get edit_purchase_order_receipt_path(scenario.purchase_order)

    page = response.parsed_body
    expect(page.at_css("input[name='receipt[rows][0][quantity]']")["value"]).to eq("2")
    expect(page.at_css("input[name='receipt[rows][0][cost]']")).to be_present
    expect(page.css("select[name='receipt[add_supply_item_id]'] option").map(&:text)).to include("Paper towels", "Dish soap", "Long-grain rice")
  end

  it "Edit's Remove and Add revise the rows without saving anything" do
    scenario = birch_order(rice_received: 10)
    sign_in caregiver_of(scenario.home)
    rows = {"0" => {supply_item_id: scenario.items[:dish_soap].id, quantity: "1", cost: ""}}

    expect {
      post edit_purchase_order_receipt_path(scenario.purchase_order), params: {add: 1,
                                                                               receipt: {edited: 1, rows:, add_supply_item_id: scenario.items[:paper_towels].id, add_quantity: "12", add_cost: "9.99"}}
    }.not_to change(InventoryLog, :count)
    expect(response).to have_http_status(:see_other)
    follow_redirect!
    page = response.parsed_body
    expect(page.at_css("input[name='receipt[rows][0][quantity]']")["value"]).to eq("1")
    expect(page.at_css("input[name='receipt[rows][1][quantity]']")["value"]).to eq("12")
    expect(page.at_css("input[name='receipt[rows][1][cost]']")["value"]).to eq("9.99")

    post edit_purchase_order_receipt_path(scenario.purchase_order), params: {remove: "0", receipt: {edited: 1, rows:}}
    follow_redirect!
    expect(response.parsed_body.at_css("input[name='receipt[rows][0][quantity]']")).to be_nil
    expect(response.parsed_body.text).to include("No items.")
  end

  it "Edit's Log Receipt logs exactly the rows shown: dish soap 1 and paper towels 12 at $9.99" do
    scenario = birch_order(rice_received: 10)
    sign_in caregiver_of(scenario.home)

    post purchase_order_receipt_path(scenario.purchase_order), params: {receipt: {edited: 1, rows: {
      "0" => {supply_item_id: scenario.items[:dish_soap].id, quantity: "1", cost: ""},
      "1" => {supply_item_id: scenario.items[:paper_towels].id, quantity: "12", cost: "9.99"}
    }}}

    expect(response).to redirect_to(purchase_order_path(scenario.purchase_order))
    expect(logged(scenario.purchase_order)).to eq("Dish soap" => [1, nil], "Paper towels" => [12, BigDecimal("9.99")])
    expect(StockLevel.find_by(home: scenario.home, supply_item: scenario.items[:paper_towels]).on_hand).to eq(12)
    expect(scenario.purchase_order.reload.status).to eq("received")
  end

  it "keeps an invalid Edit row on the Edit screen with its error and saves nothing" do
    scenario = birch_order(rice_received: 10)
    sign_in caregiver_of(scenario.home)

    expect {
      post purchase_order_receipt_path(scenario.purchase_order), params: {receipt: {edited: 1, rows: {
        "0" => {supply_item_id: scenario.items[:dish_soap].id, quantity: "-2", cost: ""}
      }}}
    }.not_to change(InventoryLog, :count)

    expect(response).to have_http_status(:unprocessable_content)
    page = response.parsed_body
    expect(page.at_css("#receipt_rows_0_errors").text).to include("Dish soap: Quantity must be greater than 0")
    expect(page.at_css("input[name='receipt[rows][0][quantity]']")["aria-invalid"]).to eq("true")
    expect(scenario.purchase_order.reload.status).to eq("partially_received")
  end

  it "accepts over-delivery from Edit and shows 12 of 10 received (+2 extra)" do
    scenario = birch_order
    sign_in caregiver_of(scenario.home)

    post purchase_order_receipt_path(scenario.purchase_order), params: {receipt: {edited: 1, rows: {
      "0" => {supply_item_id: scenario.items[:rice].id, quantity: "12", cost: ""}
    }}}
    follow_redirect!

    expect(scenario.lines[:rice].reload.received_quantity).to eq(12)
    expect(response.parsed_body.text.squish).to include("12 of 10 received (+2 extra)")
  end

  it "refuses an item outside the home owner's catalog" do
    scenario = birch_order
    sign_in caregiver_of(scenario.home)

    post purchase_order_receipt_path(scenario.purchase_order), params: {receipt: {edited: 1, rows: {
      "0" => {supply_item_id: create(:supply_item).id, quantity: "1"}
    }}}

    expect(response).to have_http_status(:not_found)
    expect(scenario.purchase_order.reload.status).to eq("placed")
  end

  it "refuses a Received order on every step" do
    scenario = birch_order
    scenario.purchase_order.receive!
    sign_in scenario.owner

    get new_purchase_order_receipt_path(scenario.purchase_order)
    expect(response).to redirect_to(purchase_order_path(scenario.purchase_order))
    expect(flash[:alert]).to eq("This order is Received and cannot be received.")

    expect {
      post purchase_order_receipt_path(scenario.purchase_order)
    }.not_to change(InventoryLog, :count)
    expect(response).to redirect_to(purchase_order_path(scenario.purchase_order))
  end

  it "refuses a Cancelled order" do
    scenario = birch_order
    scenario.purchase_order.cancel_with_reason("Closed")
    sign_in scenario.owner

    expect {
      post purchase_order_receipt_path(scenario.purchase_order)
    }.not_to change(InventoryLog, :count)
    expect(response).to redirect_to(purchase_order_path(scenario.purchase_order))
    expect(scenario.purchase_order.reload.status).to eq("cancelled")
  end

  it "refuses someone who is not staff of the home" do
    scenario = birch_order
    sign_in create(:user)

    get new_purchase_order_receipt_path(scenario.purchase_order)
    expect(response).to have_http_status(:not_found)
    expect {
      post purchase_order_receipt_path(scenario.purchase_order)
    }.not_to change(InventoryLog, :count)
    expect(response).to have_http_status(:not_found)
  end

  it "sends a guest to sign in" do
    scenario = birch_order

    post purchase_order_receipt_path(scenario.purchase_order)

    expect(response).to redirect_to("/login")
    expect(scenario.purchase_order.reload.status).to eq("placed")
  end
end
