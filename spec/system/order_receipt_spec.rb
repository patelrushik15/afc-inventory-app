require "rails_helper"

RSpec.describe "Receiving and cancelling orders", type: :system do
  around do |example|
    travel_to(Time.zone.local(2026, 12, 3, 9)) { example.run }
  end

  def sign_in(account)
    visit "/login"
    fill_in "email", with: account.email
    fill_in "password", with: "a sufficiently long password"
    find("form[action='/login']").find("[type=submit]").click
    expect(page).not_to have_current_path("/login", ignore_query: true)
    wait_for_turbo
  end

  def staff_of(home, role: "caregiver")
    create(:membership, home:, role:, user: create(:user, name: "Marcus Lee")).user
  end

  it "confirms Order Received and logs the remaining dish soap" do
    scenario = birch_order(rice_received: 10)
    sign_in staff_of(scenario.home)

    visit purchase_orders_path
    within("#order_rows") { click_link "Order Received" }
    wait_for_turbo

    expect(page).to have_css("h1", text: "Log receipt of Order for week of Dec 7 — 1 remaining item?")
    expect(page).to have_text("Long-grain rice was already received.")
    click_button "Log Receipt"
    wait_for_turbo

    expect(page).to have_current_path(purchase_order_path(scenario.purchase_order))
    expect(find("tr", text: "Dish soap").text.squish).to include("2 of 2 received", "Received")
    expect(page).to have_no_link("Order Received")
    expect(scenario.stock[:dish_soap].reload.on_hand).to eq(2)
    expect(scenario.purchase_order.reload.status).to eq("received")
  end

  it "edits the receipt rows before logging them" do
    scenario = birch_order(rice_received: 10)
    sign_in staff_of(scenario.home)

    visit new_purchase_order_receipt_path(scenario.purchase_order)
    click_link "Edit"
    wait_for_turbo

    expect(page).to have_css("h1", text: "Edit receipt · Birch House, week of Dec 7")
    fill_in "Quantity of Dish soap", with: "1"
    select "Paper towels", from: "Supply item to add"
    fill_in "Quantity to add", with: "12"
    fill_in "Cost to add", with: "9.99"
    click_button "Add"
    wait_for_turbo
    expect(page).to have_field("Quantity of Dish soap", with: "1")
    expect(page).to have_field("Quantity of Paper towels", with: "12")
    expect(page).to have_field("Cost of Paper towels", with: "9.99")

    within(".form-actions") { click_button "Log Receipt" }
    wait_for_turbo

    expect(page).to have_current_path(purchase_order_path(scenario.purchase_order))
    logs = scenario.purchase_order.receipt_logs.preload(:supply_item).to_h { |log| [log.supply_item.name, [log.quantity, log.cost]] }
    expect(logs).to eq("Dish soap" => [1, nil], "Paper towels" => [12, BigDecimal("9.99")])
    expect(scenario.purchase_order.reload.status).to eq("received")
  end

  it "splits a receipt: requires a checked item, then logs rice with over-delivery" do
    scenario = birch_order
    sign_in staff_of(scenario.home)

    visit purchase_order_path(scenario.purchase_order)
    click_link "Split Receipt"
    wait_for_turbo

    click_button "Log Receipt"
    wait_for_turbo
    expect(page).to have_text("Check at least one item")

    check "Long-grain rice"
    fill_in "Quantity of Long-grain rice", with: "12"
    click_button "Log Receipt"
    wait_for_turbo

    expect(page).to have_current_path(purchase_order_path(scenario.purchase_order))
    expect(find("tr", text: "Long-grain rice").text.squish).to include("12 of 10 received (+2 extra)")
    expect(page).to have_text("Partially received · 1 of 2 items received (Long-grain rice)")
    expect(scenario.stock[:rice].reload.on_hand).to eq(17)
  end

  it "cancels an order with a required reason" do
    scenario = birch_order(rice_received: 10)
    sign_in staff_of(scenario.home, role: "house_manager")

    visit purchase_orders_path
    within("#order_rows") { click_link "Cancel order" }
    wait_for_turbo

    expect(page).to have_css("h1", text: "Cancel Birch House order for week of Dec 7?")
    click_button "Cancel order"
    wait_for_turbo
    expect(page).to have_text("Cancel reason can't be blank")
    expect(scenario.purchase_order.reload.status).to eq("partially_received")

    fill_in "Reason (required)", with: "Dish soap is back-ordered; buying it locally this week."
    click_button "Cancel order"
    wait_for_turbo

    expect(page).to have_current_path(purchase_order_path(scenario.purchase_order))
    expect(page).to have_text("Reason: Dish soap is back-ordered; buying it locally this week.")
    expect(find("tr", text: "Dish soap").text.squish).to include("Cancelled")
    expect(scenario.purchase_order.reload.status).to eq("cancelled")
  end
end
