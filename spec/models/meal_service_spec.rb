require "rails_helper"

RSpec.describe MealService, type: :model do
  subject { build(:meal_service) }

  it "is valid with the required data" do
    is_expected.to be_valid
  end

  it "requires served_at" do
    is_expected.to validate_presence_of(:served_at)
  end

  it "requires diners_main" do
    is_expected.not_to allow_value(nil).for(:diners_main)
  end

  it "requires diners_alternative" do
    is_expected.not_to allow_value(nil).for(:diners_alternative)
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

  it "validates diners_main as an integer" do
    is_expected.to validate_numericality_of(:diners_main).only_integer.is_greater_than_or_equal_to(0)
  end

  it "validates diners_alternative as an integer" do
    is_expected.to validate_numericality_of(:diners_alternative).only_integer.is_greater_than_or_equal_to(0)
  end

  it "requires planned_meal" do
    record = build(:meal_service, planned_meal: nil)
    record.validate

    expect(record.errors[:planned_meal]).not_to be_empty
  end

  it "requires served_by" do
    record = build(:meal_service, served_by: nil)
    record.validate

    expect(record.errors[:served_by]).not_to be_empty
  end

  it "prevents deletion while InventoryLog.meal_service references the record" do
    record = create(:meal_service)
    referencing_record = create(:inventory_log, meal_service: record)

    expect(record.destroy).to be(false)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.meal_service_id).to eq(record.id)
  end
end
