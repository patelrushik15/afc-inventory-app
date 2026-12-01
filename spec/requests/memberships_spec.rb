require "rails_helper"

RSpec.describe "Membership", type: :request do
  include ActionView::RecordIdentifier

  it "show shows the requested record" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:membership, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get membership_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.user.name)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record))
  end

  it "show prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:membership, home: related_home)
    get membership_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(membership_path(record))
  end

  it "show prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:membership, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get membership_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "edit accepts a permitted edit request" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:membership, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_membership_path(record)
    expect(response).to have_http_status(:ok)
  end

  it "edit prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:membership, home: related_home)
    get edit_membership_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(edit_membership_path(record))
  end

  it "edit prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:membership, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_membership_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "update persists the submitted changes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:membership, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    role_value = "cook"
    expect(record.role).not_to eq(role_value)
    patch membership_path(record), params: {membership: {role: role_value}}
    record.reload
    expect(response).to have_http_status(:redirect)
    expect(response.location).to be_present
    expect(record.role).to eq(role_value)
  end

  it "update rejects a missing role without persisting changes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:membership, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    original_attributes = record.attributes
    patch membership_path(record), params: {membership: {role: nil}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "update prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:membership, home: related_home)
    role_value = "cook"
    original_attributes = record.attributes
    patch membership_path(record), params: {membership: {role: role_value}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to redirect_to("/login")
  end

  it "update prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:membership, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    role_value = "cook"
    original_attributes = record.attributes
    patch membership_path(record), params: {membership: {role: role_value}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:not_found)
  end

  it "destroy removes the requested record" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:membership, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete membership_path(record)
    }.to change { Membership.exists?(record.id) }.from(true).to(false)
    expect(response).to have_http_status(:redirect)
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "destroy prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:membership, home: related_home)
    expect {
      delete membership_path(record)
    }.not_to change { Membership.exists?(record.id) }
    expect(response).to redirect_to("/login")
  end

  it "destroy prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:membership, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete membership_path(record)
    }.not_to change { Membership.exists?(record.id) }
    expect(response).to have_http_status(:not_found)
  end
end
