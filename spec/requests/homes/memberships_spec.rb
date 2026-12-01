require "rails_helper"

RSpec.describe "Home staff", type: :request do
  it "new prevents a guest from accessing protected records" do
    parent_record = create(:home)
    get new_home_membership_path(parent_record)
    expect(response).to redirect_to("/login")
  end

  it "create prevents a guest from accessing protected records" do
    parent_record = create(:home)
    user_record = create(:user)
    submitted_values = {user_email: user_record.email, role: "caregiver"}
    expect {
      post home_memberships_path(parent_record), params: {membership: submitted_values}
    }.not_to change(Membership, :count)
    expect(response).to redirect_to("/login")
  end

  def sign_in(user)
    reset!
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
  end

  def maple_staff
    owner = create(:user, name: "Dana Okafor")
    home = create(:home, owner:, name: "Maple House")
    carlos = create(:membership, home:, role: "caregiver", user: create(:user, name: "Carlos Rivera"))
    priya = create(:membership, home:, role: "cook", user: create(:user, name: "Priya Shah"))
    marcus = create(:membership, home:, role: "house_manager", user: create(:user, name: "Marcus Lee"))
    {owner:, home:, carlos:, priya:, marcus:}
  end

  it "index lists accessible records" do
    data = maple_staff
    other = create(:membership)
    sign_in data[:owner]

    get home_memberships_path(data[:home])

    expect(response).to have_http_status(:ok)
    page = response.parsed_body
    expect(page.at_css("h1").text).to eq("Staff · Maple House")
    rows = page.css("[aria-label='Staff'] li")
    expect(rows.map { |row| row.text.squish }).to eq(["Carlos Rivera Caregiver Edit role Carlos Rivera", "Priya Shah Cook Edit role Priya Shah", "Marcus Lee House Manager Edit role Marcus Lee"])
    expect(page.text).not_to include(other.user.email)
    get home_path(data[:home])
    expect(response.parsed_body.text).to include("Carlos Rivera")
  end

  it "shows staff the list without Edit role or the Add form" do
    data = maple_staff
    sign_in data[:marcus].user

    get home_memberships_path(data[:home])

    page = response.parsed_body
    expect(page.css("[aria-label='Staff'] li").size).to eq(3)
    expect(page.text).not_to include("Edit role")
    expect(page.at_css("#add-staff-heading")).to be_nil
  end

  it "new accepts a permitted new-record request" do
    data = maple_staff
    sign_in data[:owner]
    get new_home_membership_path(data[:home])
    expect(response).to have_http_status(:ok)
  end

  it "new prevents another account from accessing protected records" do
    data = maple_staff
    sign_in create(:user)
    get new_home_membership_path(data[:home])
    expect(response).to have_http_status(:not_found)
    sign_in data[:marcus].user
    get new_home_membership_path(data[:home])
    expect(response).to have_http_status(:forbidden)
  end

  it "create persists the submitted values from the Staff page's Add form" do
    data = maple_staff
    newcomer = create(:user, name: "Ana Diaz", email: "ana@example.com")
    sign_in data[:owner]

    expect {
      post home_memberships_path(data[:home]), params: {membership: {user_email: " ANA@example.com ", role: "cook"}}
    }.to change(Membership, :count).by(1)

    expect(response).to redirect_to(home_memberships_path(data[:home]))
    expect(Membership.find_by!(home: data[:home], user: newcomer).role).to eq("cook")
  end

  it "create prevents another account from accessing protected records" do
    data = maple_staff
    newcomer = create(:user)
    sign_in data[:marcus].user
    expect {
      post home_memberships_path(data[:home]), params: {membership: {user_email: newcomer.email, role: "cook"}}
    }.not_to change(Membership, :count)
    expect(response).to have_http_status(:forbidden)

    sign_in create(:user)
    expect {
      post home_memberships_path(data[:home]), params: {membership: {user_email: newcomer.email, role: "cook"}}
    }.not_to change(Membership, :count)
    expect(response).to have_http_status(:not_found)
  end

  it "create rejects a missing user without persisting changes" do
    data = maple_staff
    sign_in data[:owner]
    expect {
      post home_memberships_path(data[:home]), params: {membership: {user_email: "nobody@example.com", role: "cook"}}
    }.not_to change(Membership, :count)
    expect(response).to have_http_status(:unprocessable_content)
  end
end
