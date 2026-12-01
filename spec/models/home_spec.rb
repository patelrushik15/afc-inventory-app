require "rails_helper"

RSpec.describe Home, type: :model do
  subject { build(:home) }

  it "is valid with the required data" do
    is_expected.to be_valid
  end

  it "requires name" do
    is_expected.to validate_presence_of(:name)
  end

  it "normalizes name" do
    is_expected.to normalize(:name).from(" \tMiXeD \n Text \t ").to("MiXeD \n Text")
  end

  it "requires owner" do
    record = build(:home, owner: nil)
    record.validate

    expect(record.errors[:owner]).not_to be_empty
  end

  it "deletes Membership records linked by home" do
    record = create(:home)
    referencing_record = create(:membership, home: record)
    retained_user = referencing_record.user

    record.destroy!

    expect(described_class.exists?(record.id)).to be(false)
    expect(Membership.exists?(referencing_record.id)).to be(false)
    expect(User.exists?(retained_user.id)).to be(true)
  end

  it "deletes Recipe records linked by home" do
    record = create(:home)
    referencing_record = create(:recipe, home: record)
    retained_created_by = referencing_record.created_by

    record.destroy!

    expect(described_class.exists?(record.id)).to be(false)
    expect(Recipe.exists?(referencing_record.id)).to be(false)
    expect(User.exists?(retained_created_by.id)).to be(true)
  end

  it "deletes WeeklyMenu records linked by home" do
    record = create(:home)
    referencing_record = create(:weekly_menu, home: record)

    record.destroy!

    expect(described_class.exists?(record.id)).to be(false)
    expect(WeeklyMenu.exists?(referencing_record.id)).to be(false)
  end

  it "deletes CensusEntry records linked by home" do
    record = create(:home)
    referencing_record = create(:census_entry, home: record)
    retained_recorded_by = referencing_record.recorded_by

    record.destroy!

    expect(described_class.exists?(record.id)).to be(false)
    expect(CensusEntry.exists?(referencing_record.id)).to be(false)
    expect(User.exists?(retained_recorded_by.id)).to be(true)
  end

  it "deletes StockLevel records linked by home" do
    record = create(:home)
    referencing_record = create(:stock_level, home: record)
    retained_supply_item = referencing_record.supply_item

    record.destroy!

    expect(described_class.exists?(record.id)).to be(false)
    expect(StockLevel.exists?(referencing_record.id)).to be(false)
    expect(SupplyItem.exists?(retained_supply_item.id)).to be(true)
  end

  it "prevents deletion while InventoryLog.home references the record" do
    record = create(:home)
    referencing_record = create(:inventory_log, home: record)

    expect(record.destroy).to be(false)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.home_id).to eq(record.id)
  end

  it "prevents deletion while ShoppingList.home references the record" do
    record = create(:home)
    referencing_record = create(:shopping_list, home: record)

    expect(record.destroy).to be(false)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.home_id).to eq(record.id)
  end

  it "prevents deletion while PurchaseOrder.home references the record" do
    record = create(:home)
    referencing_record = create(:purchase_order, home: record)

    expect(record.destroy).to be(false)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.home_id).to eq(record.id)
  end
end
