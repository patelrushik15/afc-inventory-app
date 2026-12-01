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

  def sign_in(user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
  end

  it "approve moves status from draft to approved and creates the home's pending order" do
    user = create(:user)
    home = create(:home, owner: user)
    record = create(:shopping_list, home: home)
    sign_in(user)
    expect {
      patch approve_shopping_list_path(record)
    }.to change(PurchaseOrder, :count).by(1)
    expect(response).to redirect_to(shopping_list_path(record))
    expect(response).to have_http_status(:see_other)
    expect(flash[:success]).to be_present
    expect(record.reload.status).to eq("approved")
    expect(record.approved_at).to be_present
    expect(record.purchase_order).to have_attributes(home: home, status: "pending")
    follow_redirect!
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("a[href='#{purchase_order_path(record.purchase_order)}']")).to be_present
  end

  it "approve is allowed to the home's House Manager" do
    home = create(:home)
    house_manager = create(:membership, home: home, role: "house_manager").user
    record = create(:shopping_list, home: home)
    sign_in(house_manager)
    get shopping_list_path(record)
    expect(response.parsed_body.css("form[action='#{approve_shopping_list_path(record)}']")).to be_present
    patch approve_shopping_list_path(record)
    expect(response).to have_http_status(:see_other)
    expect(record.reload.status).to eq("approved")
  end

  it "approve refuses a caregiver of the home and hides the button" do
    home = create(:home)
    caregiver = create(:membership, home: home, role: "caregiver").user
    record = create(:shopping_list, home: home)
    sign_in(caregiver)
    get shopping_list_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("form[action='#{approve_shopping_list_path(record)}']")).to be_empty
    expect {
      patch approve_shopping_list_path(record)
    }.not_to change(PurchaseOrder, :count)
    expect(response).to have_http_status(:forbidden)
    expect(record.reload.status).to eq("draft")
  end

  it "approve refuses another account" do
    record = create(:shopping_list)
    sign_in(create(:user))
    patch approve_shopping_list_path(record)
    expect(response).to have_http_status(:not_found)
    expect(record.reload.status).to eq("draft")
  end

  it "approve sends a guest to sign in" do
    record = create(:shopping_list)
    patch approve_shopping_list_path(record)
    expect(response).to redirect_to("/login")
    expect(record.reload.status).to eq("draft")
  end

  it "approve refuses status approved without a second order" do
    user = create(:user)
    record = create(:shopping_list, home: create(:home, owner: user))
    record.approve!
    sign_in(user)
    get shopping_list_path(record)
    expect(response.parsed_body.css("form[action='#{approve_shopping_list_path(record)}']")).to be_empty
    expect {
      patch approve_shopping_list_path(record)
    }.not_to change(PurchaseOrder, :count)
    expect(response).to redirect_to(shopping_list_path(record))
    expect(flash[:alert]).to be_present
  end
end
