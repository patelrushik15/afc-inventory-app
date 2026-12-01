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
end
