require "rails_helper"

RSpec.describe StockLevelPolicy do
  it "allows stock only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:stock_level, home: related_home)

    expect(described_class.new(record, user: user).apply(:stock?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:stock?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:stock?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:stock?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:stock?)).to be_falsey
    expect(described_class.new(build(:stock_level, home: nil), user: user).apply(:stock?)).to be_falsey
  end

  it "allows stock on exactly the records in the stock scope" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    allowed_stock_level = create(:stock_level, home: related_home)
    related_home_2 = create(:home, owner: other_user)
    other_stock_level = create(:stock_level, home: related_home_2)

    allowed_records = lambda do |account|
      StockLevel.preload(home: :memberships).select { |stock_level| described_class.new(stock_level, user: account).apply(:stock?) }
    end

    expect(allowed_records.call(user)).to include(allowed_stock_level)
    expect(allowed_records.call(user)).not_to include(other_stock_level)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(StockLevel.all, type: :active_record_relation, name: :stock)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "allows manage only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:stock_level, home: related_home)

    expect(described_class.new(record, user: user).apply(:manage?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:manage?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(build(:stock_level, home: nil), user: user).apply(:manage?)).to be_falsey
  end

  it "allows manage on exactly the records in the manage scope" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    allowed_stock_level = create(:stock_level, home: related_home)
    related_home_2 = create(:home, owner: other_user)
    other_stock_level = create(:stock_level, home: related_home_2)

    allowed_records = lambda do |account|
      StockLevel.preload(:home).select { |stock_level| described_class.new(stock_level, user: account).apply(:manage?) }
    end

    expect(allowed_records.call(user)).to include(allowed_stock_level)
    expect(allowed_records.call(user)).not_to include(other_stock_level)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(StockLevel.all, type: :active_record_relation, name: :manage)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "allows read only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:stock_level, home: related_home)

    expect(described_class.new(record, user: user).apply(:read?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:read?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(build(:stock_level, home: nil), user: user).apply(:read?)).to be_falsey
  end

  it "allows read on exactly the records in the read scope" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    allowed_stock_level = create(:stock_level, home: related_home)
    related_home_2 = create(:home, owner: other_user)
    other_stock_level = create(:stock_level, home: related_home_2)

    allowed_records = lambda do |account|
      StockLevel.preload(home: :memberships).select { |stock_level| described_class.new(stock_level, user: account).apply(:read?) }
    end

    expect(allowed_records.call(user)).to include(allowed_stock_level)
    expect(allowed_records.call(user)).not_to include(other_stock_level)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(StockLevel.all, type: :active_record_relation, name: :read)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end
end
