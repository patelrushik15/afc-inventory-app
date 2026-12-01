require "rails_helper"

RSpec.describe PurchaseOrder, type: :model do
  it "status begins in pending" do
    expect(described_class.new.status).to eq("pending")
  end

  it "status admits only its closed state set" do
    record = described_class.new
    record.write_attribute(:status, "outside_the_closed_state_set")
    record.validate

    expect(record.errors[:status]).not_to be_empty

    ["pending", "placed", "partially_received", "received", "cancelled"].each do |state|
      in_domain = described_class.new
      in_domain.write_attribute(:status, state)
      in_domain.validate

      expect(in_domain.errors[:status]).to be_empty
    end
  end

  it "status rejects direct assignment" do
    record = described_class.new
    original = record.status

    expect do
      record.status = "placed"
    end.to raise_error(AASM::NoDirectAssignmentError)
    expect(record.status).to eq(original)
  end

  it "place transitions status from pending" do
    record = build(:purchase_order)
    record.write_attribute(:status, "pending")
    effect_before = Time.current

    record.save!

    expect(record.may_place?).to be(true)
    record.place!
    record.reload
    expect(record.status).to eq("placed")
    expect(record.placed?).to be(true)
    expect(record.placed_at).to be_between(effect_before, Time.current).inclusive
  end

  it "place rejects status from placed" do
    record = build(:purchase_order)
    record.write_attribute(:status, "placed")
    effect_before = Time.utc(2001, 2, 3, 4, 5, 6)
    record.placed_at = effect_before

    record.save!

    expect(record.may_place?).to be(false)
    expect { record.place! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("placed")
    expect(record.placed_at).to eq(effect_before)
  end

  it "place rejects status from partially_received" do
    record = build(:purchase_order)
    record.write_attribute(:status, "partially_received")
    effect_before = Time.utc(2001, 2, 3, 4, 5, 6)
    record.placed_at = effect_before

    record.save!

    expect(record.may_place?).to be(false)
    expect { record.place! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("partially_received")
    expect(record.placed_at).to eq(effect_before)
  end

  it "place rejects status from received" do
    record = build(:purchase_order)
    record.write_attribute(:status, "received")
    effect_before = Time.utc(2001, 2, 3, 4, 5, 6)
    record.placed_at = effect_before

    record.save!

    expect(record.may_place?).to be(false)
    expect { record.place! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("received")
    expect(record.placed_at).to eq(effect_before)
  end

  it "place rejects status from cancelled" do
    record = build(:purchase_order)
    record.write_attribute(:status, "cancelled")
    record.cancel_reason = "cancel_reason"
    effect_before = Time.utc(2001, 2, 3, 4, 5, 6)
    record.placed_at = effect_before

    record.save!

    expect(record.may_place?).to be(false)
    expect { record.place! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("cancelled")
    expect(record.placed_at).to eq(effect_before)
  end

  it "receive_part transitions status from placed" do
    record = build(:purchase_order)
    record.write_attribute(:status, "placed")
    record.save!

    expect(record.may_receive_part?).to be(true)
    record.receive_part!
    record.reload
    expect(record.status).to eq("partially_received")
    expect(record.partially_received?).to be(true)
  end

  it "receive_part transitions status from partially_received" do
    record = build(:purchase_order)
    record.write_attribute(:status, "partially_received")
    record.save!

    expect(record.may_receive_part?).to be(true)
    record.receive_part!
    record.reload
    expect(record.status).to eq("partially_received")
    expect(record.partially_received?).to be(true)
  end

  it "receive_part rejects status from pending" do
    record = build(:purchase_order)
    record.write_attribute(:status, "pending")
    record.save!

    expect(record.may_receive_part?).to be(false)
    expect { record.receive_part! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("pending")
  end

  it "receive_part rejects status from received" do
    record = build(:purchase_order)
    record.write_attribute(:status, "received")
    record.save!

    expect(record.may_receive_part?).to be(false)
    expect { record.receive_part! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("received")
  end

  it "receive_part rejects status from cancelled" do
    record = build(:purchase_order)
    record.write_attribute(:status, "cancelled")
    record.cancel_reason = "cancel_reason"
    record.save!

    expect(record.may_receive_part?).to be(false)
    expect { record.receive_part! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("cancelled")
  end

  it "cancel transitions status from pending" do
    record = build(:purchase_order)
    record.write_attribute(:status, "pending")
    record.cancel_reason = "Supplier closed for the holiday; bought locally instead."
    record.save!

    expect(record.may_cancel?).to be(true)
    record.cancel!
    record.reload
    expect(record.status).to eq("cancelled")
    expect(record.cancelled_at).to be_present
  end

  it "cancel transitions status from placed" do
    record = build(:purchase_order)
    record.write_attribute(:status, "placed")
    record.cancel_reason = "Supplier closed for the holiday; bought locally instead."
    record.save!

    expect(record.may_cancel?).to be(true)
    record.cancel!
    record.reload
    expect(record.status).to eq("cancelled")
    expect(record.cancelled_at).to be_present
  end

  it "cancel transitions status from partially_received" do
    record = build(:purchase_order)
    record.write_attribute(:status, "partially_received")
    record.cancel_reason = "Supplier closed for the holiday; bought locally instead."
    record.save!

    expect(record.may_cancel?).to be(true)
    record.cancel!
    record.reload
    expect(record.status).to eq("cancelled")
    expect(record.cancelled_at).to be_present
  end

  it "cancel rejects status from received" do
    record = build(:purchase_order)
    record.write_attribute(:status, "received")
    effect_before = Time.utc(2001, 2, 3, 4, 5, 6)
    record.cancelled_at = effect_before

    record.save!

    expect(record.may_cancel?).to be(false)
    expect { record.cancel! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("received")
    expect(record.cancelled_at).to eq(effect_before)
  end

  it "cancel rejects status from cancelled" do
    record = build(:purchase_order)
    record.write_attribute(:status, "cancelled")
    record.cancel_reason = "cancel_reason"
    effect_before = Time.utc(2001, 2, 3, 4, 5, 6)
    record.cancelled_at = effect_before

    record.save!

    expect(record.may_cancel?).to be(false)
    expect { record.cancel! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("cancelled")
    expect(record.cancelled_at).to eq(effect_before)
  end

  it "receive transitions status from placed" do
    record = build(:purchase_order)
    record.write_attribute(:status, "placed")
    effect_before = Time.current

    record.save!

    expect(record.may_receive?).to be(true)
    record.receive!
    record.reload
    expect(record.status).to eq("received")
    expect(record.received?).to be(true)
    expect(record.received_at).to be_between(effect_before, Time.current).inclusive
  end

  it "receive transitions status from partially_received" do
    record = build(:purchase_order)
    record.write_attribute(:status, "partially_received")
    effect_before = Time.current

    record.save!

    expect(record.may_receive?).to be(true)
    record.receive!
    record.reload
    expect(record.status).to eq("received")
    expect(record.received?).to be(true)
    expect(record.received_at).to be_between(effect_before, Time.current).inclusive
  end

  it "receive rejects status from pending" do
    record = build(:purchase_order)
    record.write_attribute(:status, "pending")
    effect_before = Time.utc(2001, 2, 3, 4, 5, 6)
    record.received_at = effect_before

    record.save!

    expect(record.may_receive?).to be(false)
    expect { record.receive! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("pending")
    expect(record.received_at).to eq(effect_before)
  end

  it "receive rejects status from received" do
    record = build(:purchase_order)
    record.write_attribute(:status, "received")
    effect_before = Time.utc(2001, 2, 3, 4, 5, 6)
    record.received_at = effect_before

    record.save!

    expect(record.may_receive?).to be(false)
    expect { record.receive! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("received")
    expect(record.received_at).to eq(effect_before)
  end

  it "receive rejects status from cancelled" do
    record = build(:purchase_order)
    record.write_attribute(:status, "cancelled")
    record.cancel_reason = "cancel_reason"
    effect_before = Time.utc(2001, 2, 3, 4, 5, 6)
    record.received_at = effect_before

    record.save!

    expect(record.may_receive?).to be(false)
    expect { record.receive! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("cancelled")
    expect(record.received_at).to eq(effect_before)
  end
end
