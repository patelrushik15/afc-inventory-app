FactoryBot.define do
  factory :recipe_ingredient, class: "RecipeIngredient" do
    quantity { BigDecimal("1.0") }
    association :recipe, factory: :recipe
    association :supply_item, factory: :supply_item
  end
end
