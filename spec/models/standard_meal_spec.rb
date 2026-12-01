require "rails_helper"

RSpec.describe StandardMeal, type: :model do
  subject { build(:standard_meal) }

  it "is valid with the required data" do
    is_expected.to be_valid
  end

  it "requires day" do
    is_expected.to validate_presence_of(:day)
  end

  it "requires meal" do
    is_expected.to validate_presence_of(:meal)
  end

  it "requires standard_week" do
    record = build(:standard_meal, standard_week: nil)
    record.validate

    expect(record.errors[:standard_week]).not_to be_empty
  end

  it "requires main_recipe" do
    record = build(:standard_meal, main_recipe: nil)
    record.validate

    expect(record.errors[:main_recipe]).not_to be_empty
  end

  it "requires alternative_recipe" do
    record = build(:standard_meal, alternative_recipe: nil)
    record.validate

    expect(record.errors[:alternative_recipe]).not_to be_empty
  end

  it "requires standard_week and day and meal to be unique" do
    existing = create(:standard_meal)

    expect(existing).to validate_uniqueness_of(:meal).scoped_to(:standard_week_id, :day)
  end
end
