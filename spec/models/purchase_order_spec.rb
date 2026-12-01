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

  describe "#cancel_with_reason" do
    it "saves the reason and cancels a placed order in one step" do
      record = create(:purchase_order)
      record.place!

      expect(record.cancel_with_reason("Supplier closed for the holiday; bought locally instead.")).to be(true)

      expect(record.reload).to have_attributes(status: "cancelled", cancel_reason: "Supplier closed for the holiday; bought locally instead.")
      expect(record.cancelled_at).to be_present
    end

    it "keeps the order open with an error on the reason when the reason is blank" do
      record = create(:purchase_order)

      expect(record.cancel_with_reason("   ")).to be(false)

      expect(record.errors.full_messages_for(:cancel_reason)).to eq(["Cancel reason can't be blank"])
      expect(record.reload).to have_attributes(status: "pending", cancel_reason: nil, cancelled_at: nil)
    end

    it "cancels a partially received order and leaves its received lines, logs, and on hand alone" do
      scenario = birch_order(rice_received: 10)
      rice_log = create(:inventory_log, kind: "received", home: scenario.home, supply_item: scenario.items[:rice], quantity: 10, purchase_order: scenario.purchase_order)
      on_hand = scenario.stock[:rice].reload.on_hand

      expect(scenario.purchase_order.cancel_with_reason("Dish soap is back-ordered; buying it locally this week.")).to be(true)

      expect(scenario.purchase_order.reload.status).to eq("cancelled")
      expect(InventoryLog.exists?(rice_log.id)).to be(true)
      expect(scenario.stock[:rice].reload.on_hand).to eq(on_hand)
      expect(scenario.lines[:rice].reload.received_quantity).to eq(10)
      expect(scenario.purchase_order.pending_lines).to eq([scenario.lines[:dish_soap]])
    end

    it "refuses a received or cancelled order without changing its reason" do
      record = create(:purchase_order)
      record.place!
      record.receive!

      expect(record.cancel_with_reason("Too late")).to be(false)
      expect(record.errors.full_messages).to eq(["This order can no longer be cancelled."])
      expect(record.reload).to have_attributes(status: "received", cancel_reason: nil)

      cancelled = create(:purchase_order)
      cancelled.cancel_with_reason("First reason")
      expect(cancelled.cancel_with_reason("Second reason")).to be(false)
      expect(cancelled.reload.cancel_reason).to eq("First reason")
    end
  end
end
