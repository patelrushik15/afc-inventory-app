require "rails_helper"

RSpec.describe PlannedMeal, type: :model do
  subject { build(:planned_meal) }

  it "is valid with the required data" do
    is_expected.to be_valid
  end

  it "requires day" do
    is_expected.to validate_presence_of(:day)
  end

  it "requires meal" do
    is_expected.to validate_presence_of(:meal)
  end

  it "requires weekly_menu" do
    record = build(:planned_meal, weekly_menu: nil)
    record.validate

    expect(record.errors[:weekly_menu]).not_to be_empty
  end

  it "requires main_recipe" do
    record = build(:planned_meal, main_recipe: nil)
    record.validate

    expect(record.errors[:main_recipe]).not_to be_empty
  end

  it "requires alternative_recipe" do
    record = build(:planned_meal, alternative_recipe: nil)
    record.validate

    expect(record.errors[:alternative_recipe]).not_to be_empty
  end

  it "requires weekly_menu and day and meal to be unique" do
    existing = create(:planned_meal)

    expect(existing).to validate_uniqueness_of(:meal).scoped_to(:weekly_menu_id, :day)
  end

  it "prevents deletion while MealService.planned_meal references the record" do
    record = create(:planned_meal)
    referencing_record = create(:meal_service, planned_meal: record)

    expect(record.destroy).to be(false)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.planned_meal_id).to eq(record.id)
  end

  it "deletes MenuChangeRequest records linked by planned_meal" do
    record = create(:planned_meal)
    referencing_record = create(:menu_change_request, planned_meal: record)
    retained_requested_by = referencing_record.requested_by

    record.destroy!

    expect(described_class.exists?(record.id)).to be(false)
    expect(MenuChangeRequest.exists?(referencing_record.id)).to be(false)
    expect(User.exists?(retained_requested_by.id)).to be(true)
  end
end
