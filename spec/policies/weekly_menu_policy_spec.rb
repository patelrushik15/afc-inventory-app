require "rails_helper"
require "action_policy/rspec"

RSpec.describe WeeklyMenuPolicy do
  it "allows manage only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)

    expect(described_class.new(record, user: user).apply(:manage?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:manage?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(build(:weekly_menu, home: nil), user: user).apply(:manage?)).to be_falsey
  end

  it "allows manage on exactly the records in the manage scope" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    allowed_weekly_menu = create(:weekly_menu, home: related_home)
    related_home_2 = create(:home, owner: other_user)
    other_weekly_menu = create(:weekly_menu, home: related_home_2)

    allowed_records = lambda do |account|
      WeeklyMenu.preload(home: :memberships).select { |weekly_menu| described_class.new(weekly_menu, user: account).apply(:manage?) }
    end

    expect(allowed_records.call(user)).to include(allowed_weekly_menu)
    expect(allowed_records.call(user)).not_to include(other_weekly_menu)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(WeeklyMenu.all, type: :active_record_relation, name: :manage)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "allows read only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)

    expect(described_class.new(record, user: user).apply(:read?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:read?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(build(:weekly_menu, home: nil), user: user).apply(:read?)).to be_falsey
  end

  it "allows read on exactly the records in the read scope" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    allowed_weekly_menu = create(:weekly_menu, home: related_home)
    related_home_2 = create(:home, owner: other_user)
    other_weekly_menu = create(:weekly_menu, home: related_home_2)

    allowed_records = lambda do |account|
      WeeklyMenu.preload(home: :memberships).select { |weekly_menu| described_class.new(weekly_menu, user: account).apply(:read?) }
    end

    expect(allowed_records.call(user)).to include(allowed_weekly_menu)
    expect(allowed_records.call(user)).not_to include(other_weekly_menu)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(WeeklyMenu.all, type: :active_record_relation, name: :read)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "uses manage permissions for destroy" do
    policy = described_class.new(user: nil)
    expect(:destroy?).to be_an_alias_of(policy, :manage?)
  end
end
