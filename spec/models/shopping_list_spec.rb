require "rails_helper"

RSpec.describe ShoppingList, type: :model do
  subject { build(:shopping_list) }

  it "is valid with the required data" do
    is_expected.to be_valid
  end

  it "requires week_of" do
    is_expected.to validate_presence_of(:week_of)
  end

  it "allows approved_at to be absent" do
    is_expected.to allow_value(nil).for(:approved_at)
  end

  it "requires home" do
    record = build(:shopping_list, home: nil)
    record.validate

    expect(record.errors[:home]).not_to be_empty
  end

  it "requires home and week_of to be unique" do
    existing = create(:shopping_list)

    expect(existing).to validate_uniqueness_of(:week_of).scoped_to(:home_id)
  end

  it "prevents deletion while PurchaseOrder.shopping_list references the record" do
    record = create(:shopping_list)
    referencing_record = create(:purchase_order, shopping_list: record)

    expect(record.destroy).to be(false)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.shopping_list_id).to eq(record.id)
  end

  it "deletes ShoppingListLine records linked by shopping_list" do
    record = create(:shopping_list)
    referencing_record = create(:shopping_list_line, shopping_list: record)
    retained_supply_item = referencing_record.supply_item

    record.destroy!

    expect(described_class.exists?(record.id)).to be(false)
    expect(ShoppingListLine.exists?(referencing_record.id)).to be(false)
    expect(SupplyItem.exists?(retained_supply_item.id)).to be(true)
  end
end
