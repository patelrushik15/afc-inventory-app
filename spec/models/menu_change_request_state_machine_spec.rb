require "rails_helper"

RSpec.describe MenuChangeRequest, type: :model do
  it "status begins in requested" do
    expect(described_class.new.status).to eq("requested")
  end

  it "status admits only its closed state set" do
    record = described_class.new
    record.write_attribute(:status, "outside_the_closed_state_set")
    record.validate

    expect(record.errors[:status]).not_to be_empty

    ["requested", "approved", "rejected"].each do |state|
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

  it "approve transitions status from requested" do
    record = build(:menu_change_request)
    record.write_attribute(:status, "requested")
    effect_before = Time.current

    record.save!

    expect(record.may_approve?).to be(true)
    record.approve!
    record.reload
    expect(record.status).to eq("approved")
    expect(record.approved?).to be(true)
    expect(record.decided_at).to be_between(effect_before, Time.current).inclusive
  end

  it "approve rejects status from approved" do
    record = build(:menu_change_request)
    record.write_attribute(:status, "approved")
    effect_before = Time.utc(2001, 2, 3, 4, 5, 6)
    record.decided_at = effect_before

    record.save!

    expect(record.may_approve?).to be(false)
    expect { record.approve! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("approved")
    expect(record.decided_at).to eq(effect_before)
  end

  it "approve rejects status from rejected" do
    record = build(:menu_change_request)
    record.write_attribute(:status, "rejected")
    effect_before = Time.utc(2001, 2, 3, 4, 5, 6)
    record.decided_at = effect_before

    record.save!

    expect(record.may_approve?).to be(false)
    expect { record.approve! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("rejected")
    expect(record.decided_at).to eq(effect_before)
  end

  it "reject transitions status from requested" do
    record = build(:menu_change_request)
    record.write_attribute(:status, "requested")
    effect_before = Time.current

    record.save!

    expect(record.may_reject?).to be(true)
    record.reject!
    record.reload
    expect(record.status).to eq("rejected")
    expect(record.rejected?).to be(true)
    expect(record.decided_at).to be_between(effect_before, Time.current).inclusive
  end

  it "reject rejects status from approved" do
    record = build(:menu_change_request)
    record.write_attribute(:status, "approved")
    effect_before = Time.utc(2001, 2, 3, 4, 5, 6)
    record.decided_at = effect_before

    record.save!

    expect(record.may_reject?).to be(false)
    expect { record.reject! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("approved")
    expect(record.decided_at).to eq(effect_before)
  end

  it "reject rejects status from rejected" do
    record = build(:menu_change_request)
    record.write_attribute(:status, "rejected")
    effect_before = Time.utc(2001, 2, 3, 4, 5, 6)
    record.decided_at = effect_before

    record.save!

    expect(record.may_reject?).to be(false)
    expect { record.reject! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("rejected")
    expect(record.decided_at).to eq(effect_before)
  end

  it "approve does what menu_change_request.status.approve describes" do
    raise NotImplementedError,
      "menu_change_request.status.approve is not written yet. Replace this example with one that checks that approve! does what its owner description says: Also apply the change to this home's planned meal only: replace its main recipe with the proposed main recipe and/or its alternative recipe with the proposed alternative recipe, in the same transaction. The standard menu cycle and other homes' weeks stay unchanged."
  end

  it "a caller fires menu_change_request.status.approve" do
    raise NotImplementedError,
      "What fires menu_change_request.status.approve is not written yet. No generated page, route, or action calls MenuChangeRequest#approve!. Write an example that checks that what you add moves status from requested to approved, here or in a request or system spec, then delete this placeholder."
  end
end
