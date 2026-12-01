require "rails_helper"

RSpec.describe RecipeImport::IngredientLine do
  it "splits quantity, unit, and name" do
    expect(described_class.new("2 lb ground turkey")).to have_attributes(quantity: BigDecimal(2), unit: "lb", name: "ground turkey")
    expect(described_class.new("3 cans black beans")).to have_attributes(quantity: BigDecimal(3), unit: "can", name: "black beans")
    expect(described_class.new("1 1/2 cups of milk")).to have_attributes(quantity: BigDecimal("1.5"), unit: "cup", name: "milk")
    expect(described_class.new("½ tsp salt")).to have_attributes(quantity: BigDecimal("0.5"), unit: "tsp", name: "salt")
    expect(described_class.new("2-3 eggs")).to have_attributes(quantity: BigDecimal(2), unit: nil, name: "eggs")
    expect(described_class.new("Salt to taste")).to have_attributes(quantity: nil, unit: nil, name: "Salt to taste")
  end

  it "matches the supply item whose head noun is in the line, preferring the most shared words" do
    items = ["Frozen ground turkey", "Canned black beans", "Frozen mixed vegetables", "Rolled oats", "Cheddar cheese"].map { |name| build(:supply_item, name:) }
    match = ->(line) { described_class.new(line).match(items)&.name }

    expect(match.call("2 lb ground turkey")).to eq("Frozen ground turkey")
    expect(match.call("3 cans black beans")).to eq("Canned black beans")
    expect(match.call("1 bag frozen vegetables")).to eq("Frozen mixed vegetables")
    expect(match.call("1 tbsp chili powder")).to be_nil
  end
end
