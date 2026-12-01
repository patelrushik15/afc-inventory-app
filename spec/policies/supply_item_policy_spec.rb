require "rails_helper"
require "action_policy/rspec"

RSpec.describe SupplyItemPolicy do
  it "denies manage without a persisted account" do
    user = User.new
    record = SupplyItem.new

    expect(described_class.new(record, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(record, user: user).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:manage?)).to be_falsey
  end

  it "allows read only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    record = create(:supply_item, owner: user)

    expect(described_class.new(record, user: user).apply(:read?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:read?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(build(:supply_item, owner: nil), user: user).apply(:read?)).to be_falsey
  end

  it "allows read on exactly the records in the read scope" do
    user = create(:user)
    other_user = create(:user)
    allowed_supply_item = create(:supply_item, owner: user)
    related_user = create(:user)
    related_home = create(:home, owner: related_user)
    create(:membership, home: related_home, user: user)
    allowed_supply_item_2 = create(:supply_item, owner: related_user)
    other_supply_item = create(:supply_item, owner: other_user)
    related_user_2 = create(:user)
    related_home_2 = create(:home, owner: related_user_2)
    create(:membership, home: related_home_2, user: other_user)
    other_supply_item_2 = create(:supply_item, owner: related_user_2)

    allowed_records = lambda do |account|
      SupplyItem.preload(owner: {owned_homes: :memberships}).select { |supply_item| described_class.new(supply_item, user: account).apply(:read?) }
    end

    expect(allowed_records.call(user)).to include(allowed_supply_item, allowed_supply_item_2)
    expect(allowed_records.call(user)).not_to include(other_supply_item, other_supply_item_2)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(SupplyItem.all, type: :active_record_relation, name: :read)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "uses manage permissions for destroy" do
    policy = described_class.new(user: nil)
    expect(:destroy?).to be_an_alias_of(policy, :manage?)
  end
end
