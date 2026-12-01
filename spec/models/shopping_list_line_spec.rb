require "rails_helper"

RSpec.describe ShoppingListLine, type: :model do
  subject { build(:shopping_list_line) }

  it "is valid with the required data" do
    is_expected.to be_valid
  end

  it "requires quantity_needed" do
    is_expected.not_to allow_value(nil).for(:quantity_needed)
  end

  it "requires on_hand_at_generation" do
    is_expected.not_to allow_value(nil).for(:on_hand_at_generation)
  end

  it "requires packs_to_order" do
    is_expected.not_to allow_value(nil).for(:packs_to_order)
  end

  it "requires order_quantity" do
    is_expected.not_to allow_value(nil).for(:order_quantity)
  end

  it "requires received_quantity" do
    is_expected.not_to allow_value(nil).for(:received_quantity)
  end

  it "validates quantity_needed as a number" do
    is_expected.to validate_numericality_of(:quantity_needed).is_greater_than_or_equal_to(0)
  end

  it "validates on_hand_at_generation as a number" do
    is_expected.to validate_numericality_of(:on_hand_at_generation).is_greater_than_or_equal_to(0)
  end

  it "validates packs_to_order as an integer" do
    is_expected.to validate_numericality_of(:packs_to_order).only_integer.is_greater_than_or_equal_to(0)
  end

  it "validates order_quantity as a number" do
    is_expected.to validate_numericality_of(:order_quantity).is_greater_than_or_equal_to(0)
  end

  it "validates received_quantity as a number" do
    is_expected.to validate_numericality_of(:received_quantity).is_greater_than_or_equal_to(0)
  end

  it "requires shopping_list" do
    record = build(:shopping_list_line, shopping_list: nil)
    record.validate

    expect(record.errors[:shopping_list]).not_to be_empty
  end

  it "requires supply_item" do
    record = build(:shopping_list_line, supply_item: nil)
    record.validate

    expect(record.errors[:supply_item]).not_to be_empty
  end

  it "requires shopping_list and supply_item to be unique" do
    existing = create(:shopping_list_line)

    expect(existing).to validate_uniqueness_of(:supply_item).scoped_to(:shopping_list_id)
  end
end
