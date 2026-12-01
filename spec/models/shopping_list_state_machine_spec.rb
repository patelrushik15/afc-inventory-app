require "rails_helper"

RSpec.describe ShoppingList, type: :model do
  it "status begins in draft" do
    expect(described_class.new.status).to eq("draft")
  end

  it "status admits only its closed state set" do
    record = described_class.new
    record.write_attribute(:status, "outside_the_closed_state_set")
    record.validate

    expect(record.errors[:status]).not_to be_empty

    ["draft", "approved"].each do |state|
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
      record.status = "approved"
    end.to raise_error(AASM::NoDirectAssignmentError)
    expect(record.status).to eq(original)
  end

  it "approve transitions status from draft" do
    record = build(:shopping_list)
    record.write_attribute(:status, "draft")
    effect_before = Time.current

    record.save!

    expect(record.may_approve?).to be(true)
    record.approve!
    record.reload
    expect(record.status).to eq("approved")
    expect(record.approved?).to be(true)
    expect(record.approved_at).to be_between(effect_before, Time.current).inclusive
  end

  it "approve rejects status from approved" do
    record = build(:shopping_list)
    record.write_attribute(:status, "approved")
    effect_before = Time.utc(2001, 2, 3, 4, 5, 6)
    record.approved_at = effect_before

    record.save!

    expect(record.may_approve?).to be(false)
    expect { record.approve! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("approved")
    expect(record.approved_at).to eq(effect_before)
  end

  it "approve creates the home's pending order for the list" do
    home = create(:home)
    record = create(:shopping_list, home: home)

    expect { record.approve! }.to change(PurchaseOrder, :count).by(1)

    order = record.reload.purchase_order
    expect(order).to have_attributes(home: home, shopping_list: record, status: "pending")
    expect(home.purchase_orders).to contain_exactly(order)
  end

  it "approve leaves the list draft when its order cannot be created" do
    record = create(:shopping_list)
    allow(record).to receive(:create_purchase_order!).and_raise(ActiveRecord::RecordInvalid.new(PurchaseOrder.new))

    expect { record.approve! }.to raise_error(ActiveRecord::RecordInvalid)

    expect(record.reload).to be_draft
    expect(record.approved_at).to be_nil
    expect(PurchaseOrder.where(shopping_list: record)).to be_empty
  end

  it "approve cannot run twice for one list" do
    record = create(:shopping_list)
    record.approve!

    expect { record.approve! }.to raise_error(AASM::InvalidTransition)
    expect(PurchaseOrder.where(shopping_list: record).count).to eq(1)
  end
end
