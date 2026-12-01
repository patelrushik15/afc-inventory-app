require "rails_helper"

RSpec.describe InventoryLog, type: :model do
  subject { build(:inventory_log) }

  it "is valid with the required data" do
    is_expected.to be_valid
  end

  it "requires kind" do
    is_expected.to validate_presence_of(:kind)
  end

  it "requires quantity" do
    is_expected.not_to allow_value(nil).for(:quantity)
  end

  it "allows cost to be absent" do
    is_expected.to allow_value(nil).for(:cost)
  end

  it "requires logged_on" do
    is_expected.to validate_presence_of(:logged_on)
  end

  it "allows note to be absent" do
    is_expected.to allow_value(nil).for(:note)
  end

  it "normalizes note" do
    is_expected.to normalize(:note).from(" \tMiXeD \n Text \t ").to("MiXeD \n Text")
  end

  it "normalizes blank note to nil" do
    is_expected.to normalize(:note).from(" \t \n").to(nil)
  end

  it "validates quantity as a number" do
    is_expected.to validate_numericality_of(:quantity).is_greater_than(0)
  end

  it "validates cost as a number" do
    is_expected.to validate_numericality_of(:cost).is_greater_than_or_equal_to(0)
  end

  it "requires home" do
    record = build(:inventory_log, home: nil)
    record.validate

    expect(record.errors[:home]).not_to be_empty
  end

  it "requires supply_item" do
    record = build(:inventory_log, supply_item: nil)
    record.validate

    expect(record.errors[:supply_item]).not_to be_empty
  end

  it "requires logged_by" do
    record = build(:inventory_log, logged_by: nil)
    record.validate

    expect(record.errors[:logged_by]).not_to be_empty
  end
end
