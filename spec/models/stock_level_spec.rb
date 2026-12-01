require "rails_helper"

RSpec.describe StockLevel, type: :model do
  subject { build(:stock_level) }

  it "is valid with the required data" do
    is_expected.to be_valid
  end

  it "requires on_hand" do
    is_expected.not_to allow_value(nil).for(:on_hand)
  end

  it "requires buffer_quantity" do
    is_expected.not_to allow_value(nil).for(:buffer_quantity)
  end

  it "requires pack_size" do
    is_expected.not_to allow_value(nil).for(:pack_size)
  end

  it "allows minimum_order_quantity to be absent" do
    is_expected.to allow_value(nil).for(:minimum_order_quantity)
  end

  it "allows expected_weekly_usage to be absent" do
    is_expected.to allow_value(nil).for(:expected_weekly_usage)
  end

  it "validates on_hand as a number" do
    is_expected.to validate_numericality_of(:on_hand).is_greater_than_or_equal_to(0)
  end

  it "validates buffer_quantity as a number" do
    is_expected.to validate_numericality_of(:buffer_quantity).is_greater_than_or_equal_to(0)
  end

  it "validates pack_size as a number" do
    is_expected.to validate_numericality_of(:pack_size).is_greater_than(0)
  end

  it "validates minimum_order_quantity as a number" do
    is_expected.to validate_numericality_of(:minimum_order_quantity).is_greater_than_or_equal_to(0)
  end

  it "validates expected_weekly_usage as a number" do
    is_expected.to validate_numericality_of(:expected_weekly_usage).is_greater_than_or_equal_to(0)
  end

  it "requires home" do
    record = build(:stock_level, home: nil)
    record.validate

    expect(record.errors[:home]).not_to be_empty
  end

  it "requires supply_item" do
    record = build(:stock_level, supply_item: nil)
    record.validate

    expect(record.errors[:supply_item]).not_to be_empty
  end

  it "requires home and supply_item to be unique" do
    existing = create(:stock_level)

    expect(existing).to validate_uniqueness_of(:supply_item).scoped_to(:home_id)
  end

  it "selects the records that stock_level.low_stock describes" do
    raise NotImplementedError,
      "stock_level.low_stock is not written yet. Replace this example with one that has a record the scope includes and a record it excludes."
  end
end
