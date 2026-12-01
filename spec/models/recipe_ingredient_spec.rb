require "rails_helper"

RSpec.describe RecipeIngredient, type: :model do
  subject { build(:recipe_ingredient) }

  it "is valid with the required data" do
    is_expected.to be_valid
  end

  it "requires quantity" do
    is_expected.not_to allow_value(nil).for(:quantity)
  end

  it "allows unit to be absent" do
    is_expected.to allow_value(nil).for(:unit)
  end

  it "normalizes unit" do
    is_expected.to normalize(:unit).from(" \tMiXeD \n Text \t ").to("MiXeD \n Text")
  end

  it "normalizes blank unit to nil" do
    is_expected.to normalize(:unit).from(" \t \n").to(nil)
  end

  it "validates quantity as a number" do
    is_expected.to validate_numericality_of(:quantity).is_greater_than(0)
  end

  it "requires recipe" do
    record = build(:recipe_ingredient, recipe: nil)
    record.validate

    expect(record.errors[:recipe]).not_to be_empty
  end

  it "requires supply_item" do
    record = build(:recipe_ingredient, supply_item: nil)
    record.validate

    expect(record.errors[:supply_item]).not_to be_empty
  end
end
