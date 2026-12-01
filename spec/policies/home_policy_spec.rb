require "rails_helper"

RSpec.describe HomePolicy do
  it "allows administer only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    record = create(:home, owner: user)

    expect(described_class.new(record, user: user).apply(:administer?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:administer?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:administer?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:administer?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:administer?)).to be_falsey
    expect(described_class.new(build(:home, owner: nil), user: user).apply(:administer?)).to be_falsey
  end

  it "allows administer on exactly the records in the administer scope" do
    user = create(:user)
    other_user = create(:user)
    allowed_home = create(:home, owner: user)
    other_home = create(:home, owner: other_user)

    allowed_records = lambda do |account|
      Home.all.select { |home| described_class.new(home, user: account).apply(:administer?) }
    end

    expect(allowed_records.call(user)).to include(allowed_home)
    expect(allowed_records.call(user)).not_to include(other_home)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(Home.all, type: :active_record_relation, name: :administer)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "allows approve only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    record = create(:home, owner: user)

    expect(described_class.new(record, user: user).apply(:approve?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:approve?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:approve?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:approve?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:approve?)).to be_falsey
  end

  it "allows approve on exactly the records in the approve scope" do
    user = create(:user)
    other_user = create(:user)
    allowed_home = create(:home, owner: user)
    allowed_home_2 = create(:home)
    create(:membership, home: allowed_home_2, user: user, role: "house_manager")
    other_home = create(:home, owner: other_user)
    other_home_2 = create(:home)
    create(:membership, home: other_home_2, user: other_user, role: "house_manager")

    allowed_records = lambda do |account|
      Home.preload(:memberships).select { |home| described_class.new(home, user: account).apply(:approve?) }
    end

    expect(allowed_records.call(user)).to include(allowed_home, allowed_home_2)
    expect(allowed_records.call(user)).not_to include(other_home, other_home_2)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(Home.all, type: :active_record_relation, name: :approve)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "allows cook only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    record = create(:home, owner: user)

    expect(described_class.new(record, user: user).apply(:cook?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:cook?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:cook?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:cook?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:cook?)).to be_falsey
  end

  it "allows cook on exactly the records in the cook scope" do
    user = create(:user)
    other_user = create(:user)
    allowed_home = create(:home, owner: user)
    allowed_home_2 = create(:home)
    create(:membership, home: allowed_home_2, user: user, role: "cook")
    other_home = create(:home, owner: other_user)
    other_home_2 = create(:home)
    create(:membership, home: other_home_2, user: other_user, role: "cook")

    allowed_records = lambda do |account|
      Home.preload(:memberships).select { |home| described_class.new(home, user: account).apply(:cook?) }
    end

    expect(allowed_records.call(user)).to include(allowed_home, allowed_home_2)
    expect(allowed_records.call(user)).not_to include(other_home, other_home_2)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(Home.all, type: :active_record_relation, name: :cook)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "allows read only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    record = create(:home, owner: user)

    expect(described_class.new(record, user: user).apply(:read?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:read?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:read?)).to be_falsey
  end

  it "allows read on exactly the records in the read scope" do
    user = create(:user)
    other_user = create(:user)
    allowed_home = create(:home, owner: user)
    allowed_home_2 = create(:home)
    create(:membership, home: allowed_home_2, user: user)
    other_home = create(:home, owner: other_user)
    other_home_2 = create(:home)
    create(:membership, home: other_home_2, user: other_user)

    allowed_records = lambda do |account|
      Home.preload(:memberships).select { |home| described_class.new(home, user: account).apply(:read?) }
    end

    expect(allowed_records.call(user)).to include(allowed_home, allowed_home_2)
    expect(allowed_records.call(user)).not_to include(other_home, other_home_2)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(Home.all, type: :active_record_relation, name: :read)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end
end
