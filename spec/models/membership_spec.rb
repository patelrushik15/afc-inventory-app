require "rails_helper"

RSpec.describe Membership, type: :model do
  subject { build(:membership) }

  it "is valid with the required data" do
    is_expected.to be_valid
  end

  it "requires role" do
    is_expected.to validate_presence_of(:role)
  end

  it "requires home" do
    record = build(:membership, home: nil)
    record.validate

    expect(record.errors[:home]).not_to be_empty
  end

  it "requires user" do
    record = build(:membership, user: nil)
    record.validate

    expect(record.errors[:user]).not_to be_empty
  end

  it "requires home and user to be unique" do
    existing = create(:membership)

    expect(existing).to validate_uniqueness_of(:user).scoped_to(:home_id)
  end
end
