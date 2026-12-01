require "rails_helper"

RSpec.describe PurchaseOrder, type: :model do
  subject { build(:purchase_order) }

  it "is valid with the required data" do
    is_expected.to be_valid
  end

  it "allows placed_at to be absent" do
    is_expected.to allow_value(nil).for(:placed_at)
  end

  it "allows received_at to be absent" do
    is_expected.to allow_value(nil).for(:received_at)
  end

  it "allows cancelled_at to be absent" do
    is_expected.to allow_value(nil).for(:cancelled_at)
  end

  it "normalizes cancel_reason" do
    is_expected.to normalize(:cancel_reason).from(" \tMiXeD \n Text \t ").to("MiXeD \n Text")
  end

  it "normalizes blank cancel_reason to nil" do
    is_expected.to normalize(:cancel_reason).from(" \t \n").to(nil)
  end

  it "requires home" do
    record = build(:purchase_order, home: nil)
    record.validate

    expect(record.errors[:home]).not_to be_empty
  end

  it "requires shopping_list" do
    record = build(:purchase_order, shopping_list: nil)
    record.validate

    expect(record.errors[:shopping_list]).not_to be_empty
  end

  it "prevents deletion while InventoryLog.purchase_order references the record" do
    record = create(:purchase_order)
    referencing_record = create(:inventory_log, purchase_order: record)

    expect(record.destroy).to be(false)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.purchase_order_id).to eq(record.id)
  end
end
