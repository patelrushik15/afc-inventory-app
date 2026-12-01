require "rails_helper"

RSpec.describe "Home", type: :request do
  include ActionView::RecordIdentifier

  it "index lists accessible records" do
    user = create(:user)
    record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get homes_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.name)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record, :list))
  end

  it "index prevents a guest from accessing protected records" do
    get homes_path
    expect(response).to redirect_to("/login")
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(homes_path)
  end

  it "index prevents another account from accessing protected records" do
    owner = create(:user)
    record = create(:home, owner: owner)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get homes_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).not_to include(dom_id(record, :list))
  end

  it "show shows the requested record" do
    user = create(:user)
    record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get home_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.name)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record))
  end

  it "show prevents a guest from accessing protected records" do
    user = create(:user)
    record = create(:home, owner: user)
    get home_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(home_path(record))
  end

  it "show prevents another account from accessing protected records" do
    owner = create(:user)
    record = create(:home, owner: owner)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get home_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "new accepts a permitted new-record request" do
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get new_home_path
    expect(response).to have_http_status(:ok)
  end

  it "new prevents a guest from accessing protected records" do
    get new_home_path
    expect(response).to redirect_to("/login")
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(new_home_path)
  end

  it "create persists the submitted values" do
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    name_value = "name"
    existing_ids = Home.pluck(:id)
    expect {
      post homes_path, params: {home: {name: name_value}}
    }.to change(Home, :count).by(1)
    record = Home.where.not(id: existing_ids).sole
    expect(response).to have_http_status(:redirect)
    expect(response.location).to be_present
    expect(record.name).to eq(name_value)
  end

  it "create rejects a missing name without persisting changes" do
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      post homes_path, params: {home: {name: nil}}
    }.not_to change(Home, :count)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "create prevents a guest from accessing protected records" do
    name_value = "name"
    expect {
      post homes_path, params: {home: {name: name_value}}
    }.not_to change(Home, :count)
    expect(response).to redirect_to("/login")
  end

  it "edit accepts a permitted edit request" do
    user = create(:user)
    record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_home_path(record)
    expect(response).to have_http_status(:ok)
  end

  it "edit prevents a guest from accessing protected records" do
    user = create(:user)
    record = create(:home, owner: user)
    get edit_home_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(edit_home_path(record))
  end

  it "edit prevents another account from accessing protected records" do
    owner = create(:user)
    record = create(:home, owner: owner)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_home_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "update persists the submitted changes" do
    user = create(:user)
    record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    name_value = "name_updated"
    expect(record.name).not_to eq(name_value)
    patch home_path(record), params: {home: {name: name_value}}
    record.reload
    expect(response).to have_http_status(:redirect)
    expect(response.location).to be_present
    expect(record.name).to eq(name_value)
  end

  it "update rejects a missing name without persisting changes" do
    user = create(:user)
    record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    original_attributes = record.attributes
    patch home_path(record), params: {home: {name: nil}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "update prevents a guest from accessing protected records" do
    user = create(:user)
    record = create(:home, owner: user)
    name_value = "name_updated"
    original_attributes = record.attributes
    patch home_path(record), params: {home: {name: name_value}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to redirect_to("/login")
  end

  it "update prevents another account from accessing protected records" do
    owner = create(:user)
    record = create(:home, owner: owner)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    name_value = "name_updated"
    original_attributes = record.attributes
    patch home_path(record), params: {home: {name: name_value}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:not_found)
  end

  it "destroy removes the requested record" do
    user = create(:user)
    record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete home_path(record)
    }.to change { Home.exists?(record.id) }.from(true).to(false)
    expect(response).to have_http_status(:redirect)
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "destroy prevents a guest from accessing protected records" do
    user = create(:user)
    record = create(:home, owner: user)
    expect {
      delete home_path(record)
    }.not_to change { Home.exists?(record.id) }
    expect(response).to redirect_to("/login")
  end

  it "destroy prevents another account from accessing protected records" do
    owner = create(:user)
    record = create(:home, owner: owner)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete home_path(record)
    }.not_to change { Home.exists?(record.id) }
    expect(response).to have_http_status(:not_found)
  end

  it "show lists the home's low stock items" do
    user = create(:user)
    record = create(:home, owner: user)
    milk = create(:stock_level, home: record, supply_item: create(:supply_item, owner: user, name: "Whole milk"), on_hand: 1, buffer_quantity: 1)
    turkey = create(:stock_level, home: record, supply_item: create(:supply_item, owner: user, name: "Frozen ground turkey"), on_hand: 1, buffer_quantity: 2)
    towels = create(:stock_level, home: record, supply_item: create(:supply_item, owner: user, name: "Paper towels"), on_hand: 8, buffer_quantity: 6)
    other_home_soap = create(:stock_level, supply_item: create(:supply_item, name: "Dish soap"), on_hand: 0, buffer_quantity: 1)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get home_path(record)
    expect(response).to have_http_status(:ok)
    low_stock = response.parsed_body.css("[aria-labelledby='low-stock-levels-collection']")
    expect(low_stock.css("[id]").pluck("id")).to include(dom_id(milk, dom_id(record, :low_stock_levels)), dom_id(turkey, dom_id(record, :low_stock_levels)))
    expect(low_stock.css("[id]").pluck("id")).not_to include(dom_id(towels, dom_id(record, :low_stock_levels)), dom_id(other_home_soap, dom_id(record, :low_stock_levels)))
    expect(low_stock.text).to include("Whole milk", "Frozen ground turkey")
    expect(low_stock.text).not_to include("Paper towels", "Dish soap")
  end

  it "show lists low stock to a staff member of the home" do
    record = create(:home)
    caregiver = create(:membership, home: record, role: "caregiver").user
    create(:stock_level, home: record, supply_item: create(:supply_item, owner: record.owner, name: "Laundry detergent"), on_hand: 1, buffer_quantity: 1)
    post "/login", params: {email: caregiver.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get home_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[aria-labelledby='low-stock-levels-collection']").text).to include("Laundry detergent")
  end

  it "show says when nothing is low" do
    user = create(:user)
    record = create(:home, owner: user)
    create(:stock_level, home: record, on_hand: 5, buffer_quantity: 1)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get home_path(record)
    expect(response.parsed_body.css("[aria-labelledby='low-stock-levels-collection']").text).to include(I18n.t("homes.show.low_stock.empty"))
  end
end
