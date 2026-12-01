require "rails_helper"

RSpec.describe StandardWeek, type: :model do
  subject { build(:standard_week) }

  it "is valid with the required data" do
    is_expected.to be_valid
  end

  it "requires name" do
    is_expected.to validate_presence_of(:name)
  end

  it "normalizes name" do
    is_expected.to normalize(:name).from(" \tMiXeD \n Text \t ").to("MiXeD \n Text")
  end

  it "requires week_number" do
    is_expected.not_to allow_value(nil).for(:week_number)
  end

  it "validates week_number as an integer" do
    is_expected.to validate_numericality_of(:week_number).only_integer.is_greater_than_or_equal_to(1)
  end

  it "requires owner" do
    record = build(:standard_week, owner: nil)
    record.validate

    expect(record.errors[:owner]).not_to be_empty
  end

  it "requires owner and week_number to be unique" do
    existing = create(:standard_week)

    expect(existing).to validate_uniqueness_of(:week_number).scoped_to(:owner_id)
  end

  it "deletes StandardMeal records linked by standard_week" do
    record = create(:standard_week)
    referencing_record = create(:standard_meal, standard_week: record)
    retained_main_recipe = referencing_record.main_recipe
    retained_alternative_recipe = referencing_record.alternative_recipe

    record.destroy!

    expect(described_class.exists?(record.id)).to be(false)
    expect(StandardMeal.exists?(referencing_record.id)).to be(false)
    expect(Recipe.exists?(retained_main_recipe.id)).to be(true)
    expect(Recipe.exists?(retained_alternative_recipe.id)).to be(true)
  end

  it "clears WeeklyMenu.standard_week while retaining the record" do
    record = create(:standard_week)
    referencing_record = create(:weekly_menu, standard_week: record)

    record.destroy!

    expect(described_class.exists?(record.id)).to be(false)
    expect(referencing_record.reload.standard_week_id).to be_nil
  end
end
