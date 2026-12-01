require "rails_helper"

RSpec.describe CensusEntry, type: :model do
  subject { build(:census_entry) }

  it "is valid with the required data" do
    is_expected.to be_valid
  end

  it "requires effective_on" do
    is_expected.to validate_presence_of(:effective_on)
  end

  it "requires resident_count" do
    is_expected.not_to allow_value(nil).for(:resident_count)
  end

  it "validates resident_count as an integer" do
    is_expected.to validate_numericality_of(:resident_count).only_integer.is_greater_than_or_equal_to(0)
  end

  it "requires home" do
    record = build(:census_entry, home: nil)
    record.validate

    expect(record.errors[:home]).not_to be_empty
  end

  it "requires recorded_by" do
    record = build(:census_entry, recorded_by: nil)
    record.validate

    expect(record.errors[:recorded_by]).not_to be_empty
  end
end
