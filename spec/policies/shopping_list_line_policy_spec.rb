require "rails_helper"
require "action_policy/rspec"

RSpec.describe ShoppingListLinePolicy do
  it "allows manage only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    related_shopping_list = create(:shopping_list, home: related_home)
    record = create(:shopping_list_line, shopping_list: related_shopping_list)

    expect(described_class.new(record, user: user).apply(:manage?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:manage?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(build(:shopping_list_line, shopping_list: nil), user: user).apply(:manage?)).to be_falsey
  end

  it "allows manage on exactly the records in the manage scope" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    related_shopping_list = create(:shopping_list, home: related_home)
    allowed_shopping_list_line = create(:shopping_list_line, shopping_list: related_shopping_list)
    related_home_2 = create(:home, owner: other_user)
    related_shopping_list_2 = create(:shopping_list, home: related_home_2)
    other_shopping_list_line = create(:shopping_list_line, shopping_list: related_shopping_list_2)

    allowed_records = lambda do |account|
      ShoppingListLine.preload(shopping_list: {home: :memberships}).select { |shopping_list_line| described_class.new(shopping_list_line, user: account).apply(:manage?) }
    end

    expect(allowed_records.call(user)).to include(allowed_shopping_list_line)
    expect(allowed_records.call(user)).not_to include(other_shopping_list_line)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(ShoppingListLine.all, type: :active_record_relation, name: :manage)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "allows read only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    related_shopping_list = create(:shopping_list, home: related_home)
    record = create(:shopping_list_line, shopping_list: related_shopping_list)

    expect(described_class.new(record, user: user).apply(:read?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:read?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(build(:shopping_list_line, shopping_list: nil), user: user).apply(:read?)).to be_falsey
  end

  it "allows read on exactly the records in the read scope" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    related_shopping_list = create(:shopping_list, home: related_home)
    allowed_shopping_list_line = create(:shopping_list_line, shopping_list: related_shopping_list)
    related_home_2 = create(:home, owner: other_user)
    related_shopping_list_2 = create(:shopping_list, home: related_home_2)
    other_shopping_list_line = create(:shopping_list_line, shopping_list: related_shopping_list_2)

    allowed_records = lambda do |account|
      ShoppingListLine.preload(shopping_list: {home: :memberships}).select { |shopping_list_line| described_class.new(shopping_list_line, user: account).apply(:read?) }
    end

    expect(allowed_records.call(user)).to include(allowed_shopping_list_line)
    expect(allowed_records.call(user)).not_to include(other_shopping_list_line)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(ShoppingListLine.all, type: :active_record_relation, name: :read)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "uses manage permissions for destroy" do
    policy = described_class.new(user: nil)
    expect(:destroy?).to be_an_alias_of(policy, :manage?)
  end
end
