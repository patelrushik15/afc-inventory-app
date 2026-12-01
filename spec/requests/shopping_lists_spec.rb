require "rails_helper"

RSpec.describe "ShoppingList", type: :request do
  include ActionView::RecordIdentifier

  it "index lists accessible records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:shopping_list, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get shopping_lists_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record, :list))
  end

  it "index prevents a guest from accessing protected records" do
    get shopping_lists_path
    expect(response).to redirect_to("/login")
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(shopping_lists_path)
  end

  it "index prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:shopping_list, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get shopping_lists_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).not_to include(dom_id(record, :list))
  end

  it "show shows the requested record" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:shopping_list, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get shopping_list_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record))
  end

  it "show prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:shopping_list, home: related_home)
    get shopping_list_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(shopping_list_path(record))
  end

  it "show prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:shopping_list, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get shopping_list_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "destroy removes the requested record" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:shopping_list, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete shopping_list_path(record)
    }.to change { ShoppingList.exists?(record.id) }.from(true).to(false)
    expect(response).to have_http_status(:redirect)
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "destroy prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:shopping_list, home: related_home)
    expect {
      delete shopping_list_path(record)
    }.not_to change { ShoppingList.exists?(record.id) }
    expect(response).to redirect_to("/login")
  end

  it "destroy prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:shopping_list, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete shopping_list_path(record)
    }.not_to change { ShoppingList.exists?(record.id) }
    expect(response).to have_http_status(:not_found)
  end
end
