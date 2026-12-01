require "rails_helper"

RSpec.describe "Cancel order form", type: :request do
  def sign_in(user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
  end

  def reason(text)
    {purchase_order: {cancel_reason: text}}
  end

  it "shows the reason form, naming what stays received on a partially received order" do
    scenario = birch_order(rice_received: 10)
    sign_in scenario.owner

    get new_purchase_order_cancellation_path(scenario.purchase_order)

    expect(response).to have_http_status(:ok)
    page = response.parsed_body
    expect(page.at_css("h1").text).to eq("Cancel Birch House order for week of Dec 7?")
    expect(page.text).to include("Partially received: Long-grain rice stays received. Only Dish soap (2 bottle) still pending is cancelled.")
    expect(page.at_css("textarea[name='purchase_order[cancel_reason]']")).to be_present
  end

  it "saves the reason and cancels in one step; the rice log and on hand stay" do
    scenario = birch_order(rice_received: 10)
    rice_log = create(:inventory_log, kind: "received", home: scenario.home, supply_item: scenario.items[:rice], quantity: 10, purchase_order: scenario.purchase_order)
    on_hand = scenario.stock[:rice].reload.on_hand
    house_manager = create(:membership, home: scenario.home, role: "house_manager").user
    sign_in house_manager

    post purchase_order_cancellation_path(scenario.purchase_order), params: reason("Dish soap is back-ordered; buying it locally this week.")

    expect(response).to redirect_to(purchase_order_path(scenario.purchase_order))
    expect(flash[:success]).to eq("Order cancelled.")
    expect(scenario.purchase_order.reload).to have_attributes(status: "cancelled", cancel_reason: "Dish soap is back-ordered; buying it locally this week.")
    expect(InventoryLog.exists?(rice_log.id)).to be(true)
    expect(scenario.stock[:rice].reload.on_hand).to eq(on_hand)
    follow_redirect!
    page = response.parsed_body
    expect(page.text).to include("Reason: Dish soap is back-ordered; buying it locally this week.")
    expect(page.at_css("a[href='#{new_purchase_order_cancellation_path(scenario.purchase_order)}']")).to be_nil
    expect(page.at_css("a[href='#{new_purchase_order_receipt_path(scenario.purchase_order)}']")).to be_nil
  end

  it "keeps the order open and shows an error on a blank reason" do
    scenario = birch_order
    sign_in scenario.owner

    post purchase_order_cancellation_path(scenario.purchase_order), params: reason("  ")

    expect(response).to have_http_status(:unprocessable_content)
    page = response.parsed_body
    expect(page.at_css("#purchase_order_cancel_reason_errors").text).to include("Cancel reason can't be blank")
    expect(page.at_css("textarea[name='purchase_order[cancel_reason]']")["aria-invalid"]).to eq("true")
    expect(scenario.purchase_order.reload).to have_attributes(status: "placed", cancel_reason: nil)
  end

  it "cancels a pending order" do
    scenario = maple_week
    scenario.shopping_list.approve!
    sign_in scenario.owner

    post purchase_order_cancellation_path(scenario.shopping_list.purchase_order), params: reason("Supplier closed for the holiday; bought locally instead.")

    expect(scenario.shopping_list.purchase_order.reload.status).to eq("cancelled")
  end

  it "refuses a caregiver of the home and hides Cancel order" do
    scenario = birch_order
    caregiver = create(:membership, home: scenario.home, role: "caregiver").user
    sign_in caregiver

    get purchase_order_path(scenario.purchase_order)
    expect(response.parsed_body.at_css("a[href='#{new_purchase_order_cancellation_path(scenario.purchase_order)}']")).to be_nil
    expect(response.parsed_body.at_css("a[href='#{new_purchase_order_receipt_path(scenario.purchase_order)}']")).to be_present

    get new_purchase_order_cancellation_path(scenario.purchase_order)
    expect(response).to have_http_status(:forbidden)
    post purchase_order_cancellation_path(scenario.purchase_order), params: reason("No")
    expect(response).to have_http_status(:forbidden)
    expect(scenario.purchase_order.reload.status).to eq("placed")
  end

  it "refuses another account and a guest" do
    scenario = birch_order
    post purchase_order_cancellation_path(scenario.purchase_order), params: reason("No")
    expect(response).to redirect_to("/login")

    sign_in create(:user)
    post purchase_order_cancellation_path(scenario.purchase_order), params: reason("No")
    expect(response).to have_http_status(:not_found)
    expect(scenario.purchase_order.reload.status).to eq("placed")
  end

  it "refuses a cancelled or received order" do
    scenario = birch_order
    scenario.purchase_order.receive!
    sign_in scenario.owner

    post purchase_order_cancellation_path(scenario.purchase_order), params: reason("Too late")

    expect(response).to redirect_to(purchase_order_path(scenario.purchase_order))
    expect(flash[:alert]).to eq("This order is Received and cannot be cancelled.")
    expect(scenario.purchase_order.reload).to have_attributes(status: "received", cancel_reason: nil)
  end
end
