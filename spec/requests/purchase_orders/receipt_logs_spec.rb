require "rails_helper"

RSpec.describe "Order items received", type: :request do
  include ActionView::RecordIdentifier

  it "index lists accessible records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    parent_record = create(:purchase_order, home: related_home)
    related_home = create(:home, owner: user)
    record = create(:inventory_log, home: related_home, purchase_order: parent_record)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    dom_prefix = dom_id(parent_record, :receipt_logs)
    get purchase_order_receipt_logs_path(parent_record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record, dom_prefix))
    get purchase_order_path(parent_record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record, dom_prefix))
  end

  it "index prevents another account from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    parent_record = create(:purchase_order, home: related_home)
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:inventory_log, home: related_home, purchase_order: parent_record)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    dom_prefix = dom_id(parent_record, :receipt_logs)
    get purchase_order_receipt_logs_path(parent_record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).not_to include(dom_id(record, dom_prefix))
    get purchase_order_path(parent_record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).not_to include(dom_id(record, dom_prefix))
  end
end
