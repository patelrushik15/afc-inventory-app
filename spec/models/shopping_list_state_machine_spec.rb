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

  it "approve does what shopping_list.status.approve describes" do
    raise NotImplementedError,
      "shopping_list.status.approve is not written yet. Replace this example with one that checks that approve! does what its owner description says: Also creates the home's pending order for this list, in the same transaction."
  end

  it "a caller fires shopping_list.status.approve" do
    raise NotImplementedError,
      "What fires shopping_list.status.approve is not written yet. No generated page, route, or action calls ShoppingList#approve!. Write an example that checks that what you add moves status from draft to approved, here or in a request or system spec, then delete this placeholder."
  end
end
