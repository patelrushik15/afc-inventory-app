require "rails_helper"
require "action_policy/rspec"

RSpec.describe StandardWeekPolicy do
  it "denies manage without a persisted account" do
    user = User.new
    record = StandardWeek.new

    expect(described_class.new(record, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(record, user: user).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:manage?)).to be_falsey
  end

  it "allows read only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    record = create(:standard_week, owner: user)

    expect(described_class.new(record, user: user).apply(:read?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:read?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(build(:standard_week, owner: nil), user: user).apply(:read?)).to be_falsey
  end

  it "allows read on exactly the records in the read scope" do
    user = create(:user)
    other_user = create(:user)
    allowed_standard_week = create(:standard_week, owner: user)
    related_user = create(:user)
    related_home = create(:home, owner: related_user)
    create(:membership, home: related_home, user: user)
    allowed_standard_week_2 = create(:standard_week, owner: related_user)
    other_standard_week = create(:standard_week, owner: other_user)
    related_user_2 = create(:user)
    related_home_2 = create(:home, owner: related_user_2)
    create(:membership, home: related_home_2, user: other_user)
    other_standard_week_2 = create(:standard_week, owner: related_user_2)

    allowed_records = lambda do |account|
      StandardWeek.preload(owner: {owned_homes: :memberships}).select { |standard_week| described_class.new(standard_week, user: account).apply(:read?) }
    end

    expect(allowed_records.call(user)).to include(allowed_standard_week, allowed_standard_week_2)
    expect(allowed_records.call(user)).not_to include(other_standard_week, other_standard_week_2)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(StandardWeek.all, type: :active_record_relation, name: :read)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "uses manage permissions for destroy" do
    policy = described_class.new(user: nil)
    expect(:destroy?).to be_an_alias_of(policy, :manage?)
  end
end
