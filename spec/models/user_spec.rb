require "rails_helper"

RSpec.describe User, type: :model do
  subject { build(:user) }

  it "is valid with the required data" do
    is_expected.to be_valid
  end

  it "requires name" do
    is_expected.to validate_presence_of(:name)
  end

  it "normalizes name" do
    is_expected.to normalize(:name).from(" \tMiXeD \n Text \t ").to("MiXeD \n Text")
  end

  it "prevents deletion while Home.owner references the record" do
    record = create(:user)
    referencing_record = create(:home, owner: record)

    expect(record.destroy).to be(false)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.owner_id).to eq(record.id)
  end

  it "deletes Membership records linked by user" do
    record = create(:user)
    referencing_record = create(:membership, user: record)
    retained_home = referencing_record.home

    record.destroy!

    expect(described_class.exists?(record.id)).to be(false)
    expect(Membership.exists?(referencing_record.id)).to be(false)
    expect(Home.exists?(retained_home.id)).to be(true)
  end

  it "prevents deletion while SupplyItem.owner references the record" do
    record = create(:user)
    referencing_record = create(:supply_item, owner: record)

    expect {
      described_class.transaction(requires_new: true) { record.destroy! }
    }.to raise_error(ActiveRecord::InvalidForeignKey)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.owner_id).to eq(record.id)
  end

  it "prevents deletion while Recipe.created_by references the record" do
    record = create(:user)
    referencing_record = create(:recipe, created_by: record)

    expect {
      described_class.transaction(requires_new: true) { record.destroy! }
    }.to raise_error(ActiveRecord::InvalidForeignKey)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.created_by_id).to eq(record.id)
  end

  it "prevents deletion while StandardWeek.owner references the record" do
    record = create(:user)
    referencing_record = create(:standard_week, owner: record)

    expect {
      described_class.transaction(requires_new: true) { record.destroy! }
    }.to raise_error(ActiveRecord::InvalidForeignKey)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.owner_id).to eq(record.id)
  end

  it "prevents deletion while MealService.served_by references the record" do
    record = create(:user)
    referencing_record = create(:meal_service, served_by: record)

    expect {
      described_class.transaction(requires_new: true) { record.destroy! }
    }.to raise_error(ActiveRecord::InvalidForeignKey)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.served_by_id).to eq(record.id)
  end

  it "prevents deletion while MenuChangeRequest.requested_by references the record" do
    record = create(:user)
    referencing_record = create(:menu_change_request, requested_by: record)

    expect {
      described_class.transaction(requires_new: true) { record.destroy! }
    }.to raise_error(ActiveRecord::InvalidForeignKey)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.requested_by_id).to eq(record.id)
  end

  it "prevents deletion while CensusEntry.recorded_by references the record" do
    record = create(:user)
    referencing_record = create(:census_entry, recorded_by: record)

    expect {
      described_class.transaction(requires_new: true) { record.destroy! }
    }.to raise_error(ActiveRecord::InvalidForeignKey)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.recorded_by_id).to eq(record.id)
  end

  it "prevents deletion while InventoryLog.logged_by references the record" do
    record = create(:user)
    referencing_record = create(:inventory_log, logged_by: record)

    expect {
      described_class.transaction(requires_new: true) { record.destroy! }
    }.to raise_error(ActiveRecord::InvalidForeignKey)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.logged_by_id).to eq(record.id)
  end
end
