require "rails_helper"

RSpec.describe UserPolicy do
  it "allows employ only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    record = create(:user)
    related_home = create(:home, owner: record)
    create(:membership, home: related_home, user: user)

    expect(described_class.new(record, user: user).apply(:employ?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:employ?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:employ?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:employ?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:employ?)).to be_falsey
  end

  it "allows employ on exactly the records in the employ scope" do
    user = create(:user)
    other_user = create(:user)
    allowed_user = create(:user)
    related_home = create(:home, owner: allowed_user)
    create(:membership, home: related_home, user: user)
    other_user = create(:user)
    related_home_2 = create(:home, owner: other_user)
    create(:membership, home: related_home_2, user: other_user)

    allowed_records = lambda do |account|
      User.preload(owned_homes: :memberships).select { |user_record| described_class.new(user_record, user: account).apply(:employ?) }
    end

    expect(allowed_records.call(user)).to include(allowed_user)
    expect(allowed_records.call(user)).not_to include(other_user)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(User.all, type: :active_record_relation, name: :employ)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "allows own_homes only where its condition holds" do
    user = create(:user)
    record = create(:user)
    create(:home, owner: record)

    expect(described_class.new(record, user: user).apply(:own_homes?)).to be_truthy
    expect(described_class.new(nil, user: user).apply(:own_homes?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:own_homes?)).to be_falsey

    denied_record = create(:user)
    expect(described_class.new(denied_record, user: user).apply(:own_homes?)).to be_falsey
  end

  it "allows use_app only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    record = User.find(user.id)

    expect(described_class.new(record, user: user).apply(:use_app?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:use_app?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:use_app?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:use_app?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:use_app?)).to be_falsey
  end

  it "allows use_app on exactly the records in the use_app scope" do
    user = create(:user)
    other_user = create(:user)
    allowed_user = User.find(user.id)
    other_user = User.find(other_user.id)

    allowed_records = lambda do |account|
      User.all.select { |user_record| described_class.new(user_record, user: account).apply(:use_app?) }
    end

    expect(allowed_records.call(user)).to include(allowed_user)
    expect(allowed_records.call(user)).not_to include(other_user)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(User.all, type: :active_record_relation, name: :use_app)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end
end
