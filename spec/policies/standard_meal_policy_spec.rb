require "rails_helper"
require "action_policy/rspec"

RSpec.describe StandardMealPolicy do
  it "denies manage without a persisted account" do
    user = User.new
    record = StandardMeal.new

    expect(described_class.new(record, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(record, user: user).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:manage?)).to be_falsey
  end

  it "allows read only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_standard_week = create(:standard_week, owner: user)
    record = create(:standard_meal, standard_week: related_standard_week)

    expect(described_class.new(record, user: user).apply(:read?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:read?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(build(:standard_meal, standard_week: nil), user: user).apply(:read?)).to be_falsey
  end

  it "allows read on exactly the records in the read scope" do
    user = create(:user)
    other_user = create(:user)
    related_standard_week = create(:standard_week, owner: user)
    allowed_standard_meal = create(:standard_meal, standard_week: related_standard_week)
    related_standard_week_2 = create(:standard_week, owner: other_user)
    other_standard_meal = create(:standard_meal, standard_week: related_standard_week_2)

    allowed_records = lambda do |account|
      StandardMeal.preload(standard_week: {owner: {owned_homes: :memberships}}).select { |standard_meal| described_class.new(standard_meal, user: account).apply(:read?) }
    end

    expect(allowed_records.call(user)).to include(allowed_standard_meal)
    expect(allowed_records.call(user)).not_to include(other_standard_meal)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(StandardMeal.all, type: :active_record_relation, name: :read)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "uses manage permissions for destroy" do
    policy = described_class.new(user: nil)
    expect(:destroy?).to be_an_alias_of(policy, :manage?)
  end
end
