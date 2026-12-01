require "rails_helper"
require "action_policy/rspec"

RSpec.describe InventoryLogPolicy do
  it "allows manage only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:inventory_log, home: related_home)

    expect(described_class.new(record, user: user).apply(:manage?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:manage?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(build(:inventory_log, home: nil), user: user).apply(:manage?)).to be_falsey
  end

  it "allows manage on exactly the records in the manage scope" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    allowed_inventory_log = create(:inventory_log, home: related_home)
    related_home_2 = create(:home, owner: other_user)
    other_inventory_log = create(:inventory_log, home: related_home_2)

    allowed_records = lambda do |account|
      InventoryLog.preload(:home).select { |inventory_log| described_class.new(inventory_log, user: account).apply(:manage?) }
    end

    expect(allowed_records.call(user)).to include(allowed_inventory_log)
    expect(allowed_records.call(user)).not_to include(other_inventory_log)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(InventoryLog.all, type: :active_record_relation, name: :manage)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "allows read only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:inventory_log, home: related_home)

    expect(described_class.new(record, user: user).apply(:read?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:read?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(build(:inventory_log, home: nil), user: user).apply(:read?)).to be_falsey
  end

  it "allows read on exactly the records in the read scope" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    allowed_inventory_log = create(:inventory_log, home: related_home)
    related_home_2 = create(:home, owner: other_user)
    other_inventory_log = create(:inventory_log, home: related_home_2)

    allowed_records = lambda do |account|
      InventoryLog.preload(home: :memberships).select { |inventory_log| described_class.new(inventory_log, user: account).apply(:read?) }
    end

    expect(allowed_records.call(user)).to include(allowed_inventory_log)
    expect(allowed_records.call(user)).not_to include(other_inventory_log)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(InventoryLog.all, type: :active_record_relation, name: :read)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "uses manage permissions for destroy" do
    policy = described_class.new(user: nil)
    expect(:destroy?).to be_an_alias_of(policy, :manage?)
  end
end
