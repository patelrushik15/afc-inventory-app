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
end
