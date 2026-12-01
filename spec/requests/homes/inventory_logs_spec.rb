require "rails_helper"

RSpec.describe "Home usage and receipts", type: :request do
  it "new accepts a permitted new-record request" do
    user = create(:user)
    parent_record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get new_home_inventory_log_path(parent_record)
    expect(response).to have_http_status(:ok)
  end

  it "new prevents a guest from accessing protected records" do
    parent_record = create(:home)
    get new_home_inventory_log_path(parent_record)
    expect(response).to redirect_to("/login")
  end

  it "new prevents another account from accessing protected records" do
    user = create(:user)
    owner = create(:user)
    parent_record = create(:home, owner: owner)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get new_home_inventory_log_path(parent_record)
    expect(response).to have_http_status(:not_found)
  end

  it "new_supply_item_options lists the supply items whose name contains the search, ignoring case" do
    user = create(:user)
    parent_record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    matching = create(:supply_item, owner: user, name: "name_updated")
    create(:supply_item, owner: user, name: "name")
    get new_home_inventory_log_supply_item_options_path(parent_record), params: {q: matching.name.upcase}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([{"label" => matching.name, "value" => matching.id}])
  end

  it "new_supply_item_options lists at most 20 supply items" do
    user = create(:user)
    parent_record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    21.times do
      create(:supply_item, owner: user)
    end
    get new_home_inventory_log_supply_item_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.length).to eq(20)
  end

  it "new_supply_item_options matches % and _ in the search literally" do
    user = create(:user)
    parent_record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    create(:supply_item, owner: user, name: "name_updated")
    get new_home_inventory_log_supply_item_options_path(parent_record), params: {q: "%_"}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([])
  end

  it "new_supply_item_options ignores a NUL byte in the search" do
    user = create(:user)
    parent_record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    matching = create(:supply_item, owner: user, name: "name_updated")
    get new_home_inventory_log_supply_item_options_path(parent_record), params: {q: "#{matching.name}\u0000"}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("value")).to include(matching.id)
  end

  it "new_supply_item_options never lists another account's supply items" do
    user = create(:user)
    parent_record = create(:home, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    accessible = create(:supply_item, owner: user)
    other_user = create(:user)
    inaccessible = create(:supply_item, owner: other_user)
    get new_home_inventory_log_supply_item_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:ok)
    values = response.parsed_body.pluck("value")
    expect(values).to include(accessible.id)
    expect(values).not_to include(inaccessible.id)
  end

  it "new_supply_item_options refuses a signed-out request" do
    parent_record = create(:home)
    get new_home_inventory_log_supply_item_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  it "new_supply_item_options refuses another account's parent" do
    user = create(:user)
    owner = create(:user)
    parent_record = create(:home, owner: owner)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get new_home_inventory_log_supply_item_options_path(parent_record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end
end
