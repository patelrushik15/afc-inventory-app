require "rails_helper"

RSpec.describe "PurchaseOrder", type: :request do
  include ActionView::RecordIdentifier

  it "index lists accessible records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    descriptor_record = create(:shopping_list, home: related_home)
    related_home = create(:home, owner: user)
    record = create(:purchase_order, home: related_home, shopping_list: descriptor_record)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get purchase_orders_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record, :list))
  end

  it "index prevents a guest from accessing protected records" do
    get purchase_orders_path
    expect(response).to redirect_to("/login")
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(purchase_orders_path)
  end

  it "index prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:purchase_order, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get purchase_orders_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).not_to include(dom_id(record, :list))
  end

  it "show shows the requested record" do
    user = create(:user)
    related_home = create(:home, owner: user)
    descriptor_record = create(:shopping_list, home: related_home)
    related_home = create(:home, owner: user)
    record = create(:purchase_order, home: related_home, shopping_list: descriptor_record)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get purchase_order_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record))
  end

  it "show prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:purchase_order, home: related_home)
    get purchase_order_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(purchase_order_path(record))
  end

  it "show prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:purchase_order, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get purchase_order_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "edit accepts a permitted edit request" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:purchase_order, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_purchase_order_path(record)
    expect(response).to have_http_status(:ok)
  end

  it "edit prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:purchase_order, home: related_home)
    get edit_purchase_order_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(edit_purchase_order_path(record))
  end

  it "edit prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:purchase_order, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_purchase_order_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "update persists the submitted changes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:purchase_order, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    cancel_reason_value = "cancel_reason_updated"
    expect(record.cancel_reason).not_to eq(cancel_reason_value)
    patch purchase_order_path(record), params: {purchase_order: {cancel_reason: cancel_reason_value}}
    record.reload
    expect(response).to have_http_status(:redirect)
    expect(response.location).to be_present
    expect(record.cancel_reason).to eq(cancel_reason_value)
  end

  it "update prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:purchase_order, home: related_home)
    cancel_reason_value = "cancel_reason_updated"
    original_attributes = record.attributes
    patch purchase_order_path(record), params: {purchase_order: {cancel_reason: cancel_reason_value}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to redirect_to("/login")
  end

  it "update prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:purchase_order, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    cancel_reason_value = "cancel_reason_updated"
    original_attributes = record.attributes
    patch purchase_order_path(record), params: {purchase_order: {cancel_reason: cancel_reason_value}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:not_found)
  end

  it "receive_part moves status from placed to partially_received" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:purchase_order, home: related_home)
    record.place!
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    patch receive_part_purchase_order_path(record)
    expect(response).to have_http_status(:see_other)
    expect(flash[:success]).to be_present
    expect(record.reload.status).to eq("partially_received")
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "receive_part refuses another account" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:purchase_order, home: related_home)
    record.place!
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    patch receive_part_purchase_order_path(record)
    expect(response).to have_http_status(:not_found)
    expect(record.reload.status).to eq("placed")
  end

  it "receive_part sends a guest to sign in" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:purchase_order, home: related_home)
    record.place!
    patch receive_part_purchase_order_path(record)
    expect(response).to redirect_to("/login")
    expect(record.reload.status).to eq("placed")
  end

  it "receive_part refuses status pending" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:purchase_order, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    patch receive_part_purchase_order_path(record)
    expect(response).to redirect_to(purchase_order_path(record))
    expect(flash[:alert]).to be_present
    expect(record.reload.status).to eq("pending")
  end

  it "receive moves status from placed to received" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:purchase_order, home: related_home)
    record.place!
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    patch receive_purchase_order_path(record)
    expect(response).to have_http_status(:see_other)
    expect(flash[:success]).to be_present
    expect(record.reload.status).to eq("received")
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "receive refuses another account" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:purchase_order, home: related_home)
    record.place!
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    patch receive_purchase_order_path(record)
    expect(response).to have_http_status(:not_found)
    expect(record.reload.status).to eq("placed")
  end

  it "receive sends a guest to sign in" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:purchase_order, home: related_home)
    record.place!
    patch receive_purchase_order_path(record)
    expect(response).to redirect_to("/login")
    expect(record.reload.status).to eq("placed")
  end

  it "receive refuses status pending" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:purchase_order, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    patch receive_purchase_order_path(record)
    expect(response).to redirect_to(purchase_order_path(record))
    expect(flash[:alert]).to be_present
    expect(record.reload.status).to eq("pending")
  end

  it "place moves status from pending to placed" do
    user = create(:user)
    record = create(:purchase_order, home: create(:home, owner: user))
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    patch place_purchase_order_path(record)
    expect(response).to redirect_to(purchase_order_path(record))
    expect(flash[:success]).to be_present
    expect(record.reload.status).to eq("placed")
    expect(record.placed_at).to be_present
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "place refuses another account" do
    record = create(:purchase_order)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    patch place_purchase_order_path(record)
    expect(response).to have_http_status(:not_found)
    expect(record.reload.status).to eq("pending")
  end

  it "place refuses status placed" do
    user = create(:user)
    record = create(:purchase_order, home: create(:home, owner: user))
    record.place!
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    patch place_purchase_order_path(record)
    expect(response).to redirect_to(purchase_order_path(record))
    expect(flash[:alert]).to be_present
    expect(record.reload.status).to eq("placed")
  end

  it "place sends a guest to sign in" do
    record = create(:purchase_order)
    patch place_purchase_order_path(record)
    expect(response).to redirect_to("/login")
    expect(record.reload.status).to eq("pending")
  end

  it "cancel moves status from pending to cancelled once the reason is saved" do
    user = create(:user)
    record = create(:purchase_order, home: create(:home, owner: user), cancel_reason: "Supplier closed for the holiday; bought locally instead.")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    patch cancel_purchase_order_path(record)
    expect(response).to redirect_to(purchase_order_path(record))
    expect(flash[:success]).to be_present
    expect(record.reload.status).to eq("cancelled")
    expect(record.cancelled_at).to be_present
  end

  it "cancel without a saved reason keeps the order open" do
    user = create(:user)
    record = create(:purchase_order, home: create(:home, owner: user))
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    patch cancel_purchase_order_path(record)
    expect(response).to redirect_to(purchase_order_path(record))
    expect(flash[:alert]).to include("Cancel reason can't be blank")
    expect(record.reload.status).to eq("pending")
  end

  it "cancel refuses another account" do
    record = create(:purchase_order, cancel_reason: "Closed")
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    patch cancel_purchase_order_path(record)
    expect(response).to have_http_status(:not_found)
    expect(record.reload.status).to eq("pending")
  end

  it "cancel refuses status received" do
    user = create(:user)
    record = create(:purchase_order, home: create(:home, owner: user), cancel_reason: "Closed")
    record.place!
    record.receive!
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    patch cancel_purchase_order_path(record)
    expect(response).to redirect_to(purchase_order_path(record))
    expect(flash[:alert]).to be_present
    expect(record.reload.status).to eq("received")
  end

  it "cancel sends a guest to sign in" do
    record = create(:purchase_order, cancel_reason: "Closed")
    patch cancel_purchase_order_path(record)
    expect(response).to redirect_to("/login")
    expect(record.reload.status).to eq("pending")
  end

  describe "Orders list and order page" do
    def sign_in(user)
      post "/login", params: {email: user.email, password: "a sufficiently long password"}
      expect(response).to have_http_status(:redirect)
    end

    def row(page, purchase_order)
      page.at_css("##{dom_id(purchase_order, :list)}")
    end

    def links(node)
      node.css("a.btn, button").map { |element| element.children.reject { |child| child["class"] == "sr-only" }.map(&:text).join.squish }
    end

    it "shows each order's state, reason, and only the buttons the person may use" do
      travel_to(Time.zone.local(2026, 12, 3, 9)) do
        marcus = create(:user, name: "Marcus Lee")
        birch = birch_order(rice_received: 10)
        create(:membership, home: birch.home, user: marcus, role: "caregiver")
        maple = create(:home, owner: birch.owner, name: "Maple House")
        create(:membership, home: maple, user: marcus, role: "house_manager")
        pending_list = create(:shopping_list, home: maple, week_of: Date.new(2026, 12, 7))
        pending_list.approve!
        received_list = create(:shopping_list, home: maple, week_of: Date.new(2026, 11, 30))
        received_list.approve!
        received_order = received_list.purchase_order
        received_order.place!
        received_order.receive!
        received_order.update!(placed_at: Time.zone.local(2026, 11, 27, 16), received_at: Time.zone.local(2026, 11, 28, 14, 30))
        cancelled_list = create(:shopping_list, home: maple, week_of: Date.new(2026, 11, 23))
        cancelled_list.approve!
        cancelled_order = cancelled_list.purchase_order
        cancelled_order.cancel_with_reason("Supplier closed for the holiday; bought locally instead.")
        cancelled_order.update!(cancelled_at: Time.zone.local(2026, 11, 21, 9))
        sign_in marcus

        get purchase_orders_path

        page = response.parsed_body
        pending = row(page, pending_list.purchase_order)
        expect(pending.at_css(".order-title").text).to eq("Maple House · week of Dec 7")
        expect(pending.at_css(".order-meta").text).to eq("Pending · created Dec 3")
        expect(links(pending)).to eq(["Order Placed", "Cancel order"])
        partial = row(page, birch.purchase_order)
        expect(partial.at_css(".order-meta").text).to eq("Partially received · 1 of 2 items received (Long-grain rice)")
        expect(links(partial)).to eq(["Split Receipt", "Order Received"])
        received = row(page, received_order)
        expect(received.at_css(".order-meta").text).to eq("Placed Nov 27")
        expect(received.at_css(".badge").text.squish).to eq("Received ✓ Nov 28, 2026")
        expect(links(received)).to be_empty
        cancelled = row(page, cancelled_order)
        expect(cancelled.at_css(".order-meta").text).to eq("Cancelled Nov 21 · Reason: Supplier closed for the holiday; bought locally instead.")
        expect(cancelled.at_css(".badge").text.squish).to eq("Cancelled")
        expect(links(cancelled)).to be_empty
      end
    end

    it "lists the order's items with what was received" do
      scenario = birch_order(rice_received: 10)
      sign_in scenario.owner

      get purchase_order_path(scenario.purchase_order)

      page = response.parsed_body
      expect(page.at_css("##{dom_id(scenario.lines[:rice], :order)}").css("th, td").map { |cell| cell.text.squish }).to eq(["Long-grain rice", "10 lb", "10 of 10 received", "Received"])
      expect(page.at_css("##{dom_id(scenario.lines[:dish_soap], :order)}").css("th, td").map { |cell| cell.text.squish }).to eq(["Dish soap", "2 bottle", "0 of 2 received", "Pending"])
      expect(page.css("a.btn").map { |link| link.text.squish }).to include("Split Receipt", "Order Received", "Cancel order")
    end

    it "receive logs every still-pending line for its remaining quantity before marking the order Received" do
      scenario = birch_order(rice_received: 10)
      sign_in scenario.owner

      patch receive_purchase_order_path(scenario.purchase_order)

      expect(response).to redirect_to(purchase_order_path(scenario.purchase_order))
      expect(scenario.purchase_order.receipt_logs.sole).to have_attributes(supply_item: scenario.items[:dish_soap], quantity: 2)
      expect(scenario.stock[:dish_soap].reload.on_hand).to eq(2)
      expect(scenario.purchase_order.reload.status).to eq("received")
    end
  end
end
