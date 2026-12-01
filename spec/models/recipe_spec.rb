require "rails_helper"

RSpec.describe Recipe, type: :model do
  subject { build(:recipe) }

  it "is valid with the required data" do
    is_expected.to be_valid
  end

  it "requires name" do
    is_expected.to validate_presence_of(:name)
  end

  it "normalizes name" do
    is_expected.to normalize(:name).from(" \tMiXeD \n Text \t ").to("MiXeD \n Text")
  end

  it "allows meal_type to be absent" do
    is_expected.to allow_value(nil).for(:meal_type)
  end

  it "requires servings" do
    is_expected.not_to allow_value(nil).for(:servings)
  end

  it "allows instructions to be absent" do
    is_expected.to allow_value(nil).for(:instructions)
  end

  it "allows source_url to be absent" do
    is_expected.to allow_value(nil).for(:source_url)
  end

  it "normalizes source_url" do
    is_expected.to normalize(:source_url).from(" \tMiXeD \n Text \t ").to("MiXeD \n Text")
  end

  it "normalizes blank source_url to nil" do
    is_expected.to normalize(:source_url).from(" \t \n").to(nil)
  end

  it "validates servings as an integer" do
    is_expected.to validate_numericality_of(:servings).only_integer.is_greater_than_or_equal_to(1)
  end

  it "validates source_url as an http or https URL" do
    is_expected.to allow_values("https://example.com", nil).for(:source_url).with_message(:url)
    is_expected.not_to allow_value("example.com").for(:source_url).with_message(:url)
  end

  it "requires created_by" do
    record = build(:recipe, created_by: nil)
    record.validate

    expect(record.errors[:created_by]).not_to be_empty
  end

  it "clears Recipe.based_on while retaining the record" do
    record = create(:recipe)
    referencing_record = create(:recipe, based_on: record)

    record.destroy!

    expect(described_class.exists?(record.id)).to be(false)
    expect(referencing_record.reload.based_on_id).to be_nil
  end

  it "deletes RecipeIngredient records linked by recipe" do
    record = create(:recipe)
    referencing_record = create(:recipe_ingredient, recipe: record)
    retained_supply_item = referencing_record.supply_item

    record.destroy!

    expect(described_class.exists?(record.id)).to be(false)
    expect(RecipeIngredient.exists?(referencing_record.id)).to be(false)
    expect(SupplyItem.exists?(retained_supply_item.id)).to be(true)
  end

  it "prevents deletion while StandardMeal.main_recipe references the record" do
    record = create(:recipe)
    referencing_record = create(:standard_meal, main_recipe: record)

    expect(record.destroy).to be(false)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.main_recipe_id).to eq(record.id)
  end

  it "prevents deletion while StandardMeal.alternative_recipe references the record" do
    record = create(:recipe)
    referencing_record = create(:standard_meal, alternative_recipe: record)

    expect(record.destroy).to be(false)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.alternative_recipe_id).to eq(record.id)
  end

  it "prevents deletion while PlannedMeal.main_recipe references the record" do
    record = create(:recipe)
    referencing_record = create(:planned_meal, main_recipe: record)

    expect(record.destroy).to be(false)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.main_recipe_id).to eq(record.id)
  end

  it "prevents deletion while PlannedMeal.alternative_recipe references the record" do
    record = create(:recipe)
    referencing_record = create(:planned_meal, alternative_recipe: record)

    expect(record.destroy).to be(false)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.alternative_recipe_id).to eq(record.id)
  end

  it "prevents deletion while MenuChangeRequest.proposed_main_recipe references the record" do
    record = create(:recipe)
    referencing_record = create(:menu_change_request, proposed_main_recipe: record)

    expect(record.destroy).to be(false)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.proposed_main_recipe_id).to eq(record.id)
  end

  it "prevents deletion while MenuChangeRequest.proposed_alternative_recipe references the record" do
    record = create(:recipe)
    referencing_record = create(:menu_change_request, proposed_alternative_recipe: record)

    expect(record.destroy).to be(false)

    expect(described_class.exists?(record.id)).to be(true)
    expect(referencing_record.reload.proposed_alternative_recipe_id).to eq(record.id)
  end
end
