require "rails_helper"

RSpec.describe WeeklyMenu, type: :model do
  subject { build(:weekly_menu) }

  it "is valid with the required data" do
    is_expected.to be_valid
  end

  it "requires week_of" do
    is_expected.to validate_presence_of(:week_of)
  end

  it "requires home" do
    record = build(:weekly_menu, home: nil)
    record.validate

    expect(record.errors[:home]).not_to be_empty
  end

  it "requires home and week_of to be unique" do
    existing = create(:weekly_menu)

    expect(existing).to validate_uniqueness_of(:week_of).scoped_to(:home_id)
  end

  it "deletes PlannedMeal records linked by weekly_menu" do
    record = create(:weekly_menu)
    referencing_record = create(:planned_meal, weekly_menu: record)
    retained_main_recipe = referencing_record.main_recipe
    retained_alternative_recipe = referencing_record.alternative_recipe

    record.destroy!

    expect(described_class.exists?(record.id)).to be(false)
    expect(PlannedMeal.exists?(referencing_record.id)).to be(false)
    expect(Recipe.exists?(retained_main_recipe.id)).to be(true)
    expect(Recipe.exists?(retained_alternative_recipe.id)).to be(true)
  end

  describe "#save_with_standard_meals" do
    it "creates one planned meal per standard meal with the same day, meal, main, and alternative" do
      standard_week = create(:standard_week)
      meals = create_list(:standard_meal, 2, standard_week:)
      menu = build(:weekly_menu, standard_week:)

      expect(menu.save_with_standard_meals).to be(true)

      expect(menu.planned_meals.order(:id).map { |meal| [meal.day, meal.meal, meal.main_recipe_id, meal.alternative_recipe_id] })
        .to eq(meals.map { |meal| [meal.day, meal.meal, meal.main_recipe_id, meal.alternative_recipe_id] })
    end

    it "saves nothing when the menu is invalid" do
      standard_week = create(:standard_week)
      create(:standard_meal, standard_week:)
      menu = build(:weekly_menu, standard_week:, week_of: nil)

      expect(menu.save_with_standard_meals).to be(false)
      expect(PlannedMeal.count).to eq(0)
    end
  end
end
