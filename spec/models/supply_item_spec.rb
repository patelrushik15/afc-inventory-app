require "rails_helper"

RSpec.describe SupplyItem, type: :model do
  subject { build(:supply_item) }

  it "is valid with the required data" do
    is_expected.to be_valid
  end

  it "requires name" do
    is_expected.to validate_presence_of(:name)
  end

  it "normalizes name" do
    is_expected.to normalize(:name).from(" \tMiXeD \n Text \t ").to("MiXeD \n Text")
  end

  it "requires storage_type" do
    is_expected.to validate_presence_of(:storage_type)
  end

  it "requires unit" do
    is_expected.to validate_presence_of(:unit)
  end

  it "normalizes unit" do
    is_expected.to normalize(:unit).from(" \tMiXeD \n Text \t ").to("MiXeD \n Text")
  end

  it "allows notes to be absent" do
    is_expected.to allow_value(nil).for(:notes)
  end

  it "requires owner" do
    record = build(:supply_item, owner: nil)
    record.validate

    expect(record.errors[:owner]).not_to be_empty
  end

  it "requires owner and name to be unique" do
    existing = create(:supply_item)

    expect(existing).to validate_uniqueness_of(:name).scoped_to(:owner_id)
  end

  it "prevents deletion while RecipeIngredient.supply_item references the record" do
    record = create(:supply_item)
    referencing_record = create(:recipe_ingredient, supply_item: record)

    expect(record.destroy).to be(false)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.supply_item_id).to eq(record.id)
  end

  it "prevents deletion while StockLevel.supply_item references the record" do
    record = create(:supply_item)
    referencing_record = create(:stock_level, supply_item: record)

    expect(record.destroy).to be(false)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.supply_item_id).to eq(record.id)
  end

  it "prevents deletion while InventoryLog.supply_item references the record" do
    record = create(:supply_item)
    referencing_record = create(:inventory_log, supply_item: record)

    expect(record.destroy).to be(false)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.supply_item_id).to eq(record.id)
  end

  it "prevents deletion while ShoppingListLine.supply_item references the record" do
    record = create(:supply_item)
    referencing_record = create(:shopping_list_line, supply_item: record)

    expect(record.destroy).to be(false)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.supply_item_id).to eq(record.id)
  end
end
