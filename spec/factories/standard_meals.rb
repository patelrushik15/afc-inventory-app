FactoryBot.define do
  factory :standard_meal, class: "StandardMeal" do
    sequence(:day, (1..7).to_enum) { |n| ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"].fetch(n - 1) }
    meal { "breakfast" }
    association :standard_week, factory: :standard_week
    association :main_recipe, factory: :recipe
    association :alternative_recipe, factory: :recipe
  end
end
