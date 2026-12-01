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

  describe "#date and #today?" do
    it "places each day in its menu's week" do
      menu = build(:weekly_menu, week_of: Date.new(2026, 12, 7))
      expect(build(:planned_meal, weekly_menu: menu, day: "monday").date).to eq(Date.new(2026, 12, 7))
      expect(build(:planned_meal, weekly_menu: menu, day: "sunday").date).to eq(Date.new(2026, 12, 13))
    end

    it "keeps a week that starts on another weekday within its seven days" do
      menu = build(:weekly_menu, week_of: Date.new(2026, 12, 9))
      expect(build(:planned_meal, weekly_menu: menu, day: "wednesday").date).to eq(Date.new(2026, 12, 9))
      expect(build(:planned_meal, weekly_menu: menu, day: "monday").date).to eq(Date.new(2026, 12, 14))
    end

    it "follows New York's date, not UTC's, around midnight and the DST change" do
      menu = build(:weekly_menu, week_of: Date.new(2026, 11, 2))
      sunday = build(:planned_meal, weekly_menu: menu, day: "sunday")
      monday = build(:planned_meal, weekly_menu: menu, day: "monday")

      # Sunday, Nov 1, 2026 is the fall-back day; 11:30 PM EST is 04:30 UTC Monday.
      travel_to(Time.utc(2026, 11, 2, 4, 30)) do
        expect(monday.today?).to be(false)
      end
      travel_to(Time.utc(2026, 11, 2, 5, 0)) do
        expect(monday.today?).to be(true)
      end
      travel_to(Time.utc(2026, 11, 9, 4, 59)) do
        expect(sunday.today?).to be(true)
      end
    end
  end
end
