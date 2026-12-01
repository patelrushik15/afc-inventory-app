require "rails_helper"

RSpec.describe ShoppingListPolicy do
  it "allows decide only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:shopping_list, home: related_home)

    expect(described_class.new(record, user: user).apply(:decide?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:decide?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:decide?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:decide?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:decide?)).to be_falsey
    expect(described_class.new(build(:shopping_list, home: nil), user: user).apply(:decide?)).to be_falsey
  end

  it "allows decide on exactly the records in the decide scope" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    allowed_shopping_list = create(:shopping_list, home: related_home)
    related_home_2 = create(:home, owner: other_user)
    other_shopping_list = create(:shopping_list, home: related_home_2)

    allowed_records = lambda do |account|
      ShoppingList.preload(home: :memberships).select { |shopping_list| described_class.new(shopping_list, user: account).apply(:decide?) }
    end

    expect(allowed_records.call(user)).to include(allowed_shopping_list)
    expect(allowed_records.call(user)).not_to include(other_shopping_list)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(ShoppingList.all, type: :active_record_relation, name: :decide)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "allows read only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:shopping_list, home: related_home)

    expect(described_class.new(record, user: user).apply(:read?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:read?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(build(:shopping_list, home: nil), user: user).apply(:read?)).to be_falsey
  end

  it "allows read on exactly the records in the read scope" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    allowed_shopping_list = create(:shopping_list, home: related_home)
    related_home_2 = create(:home, owner: other_user)
    other_shopping_list = create(:shopping_list, home: related_home_2)

    allowed_records = lambda do |account|
      ShoppingList.preload(home: :memberships).select { |shopping_list| described_class.new(shopping_list, user: account).apply(:read?) }
    end

    expect(allowed_records.call(user)).to include(allowed_shopping_list)
    expect(allowed_records.call(user)).not_to include(other_shopping_list)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(ShoppingList.all, type: :active_record_relation, name: :read)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end
end
