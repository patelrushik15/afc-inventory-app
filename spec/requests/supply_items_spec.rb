require "rails_helper"

RSpec.describe "SupplyItem", type: :request do
  include ActionView::RecordIdentifier

  it "index lists accessible records" do
    user = create(:user)
    record = create(:supply_item, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get supply_items_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.name)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record, :list))
  end

  it "index prevents a guest from accessing protected records" do
    get supply_items_path
    expect(response).to redirect_to("/login")
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(supply_items_path)
  end

  it "index prevents another account from accessing protected records" do
    owner = create(:user)
    record = create(:supply_item, owner: owner)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get supply_items_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).not_to include(dom_id(record, :list))
  end

  it "show shows the requested record" do
    user = create(:user)
    record = create(:supply_item, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get supply_item_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.name)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record))
  end

  it "show prevents a guest from accessing protected records" do
    user = create(:user)
    record = create(:supply_item, owner: user)
    get supply_item_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(supply_item_path(record))
  end

  it "show prevents another account from accessing protected records" do
    owner = create(:user)
    record = create(:supply_item, owner: owner)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get supply_item_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "new prevents a guest from accessing protected records" do
    get new_supply_item_path
    expect(response).to redirect_to("/login")
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(new_supply_item_path)
  end

  it "create prevents a guest from accessing protected records" do
    name_value = "name"
    storage_type_value = "pantry"
    unit_value = "unit"
    notes_value = "notes"
    expect {
      post supply_items_path, params: {supply_item: {name: name_value, storage_type: storage_type_value, unit: unit_value, notes: notes_value}}
    }.not_to change(SupplyItem, :count)
    expect(response).to redirect_to("/login")
  end
end
