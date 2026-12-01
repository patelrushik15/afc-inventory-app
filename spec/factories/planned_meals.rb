FactoryBot.define do
  factory :planned_meal, class: "PlannedMeal" do
    sequence(:day, (1..7).to_enum) { |n| ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"].fetch(n - 1) }
    meal { "breakfast" }
    association :weekly_menu, factory: :weekly_menu
    association :main_recipe, factory: :recipe
    association :alternative_recipe, factory: :recipe
  end
end
