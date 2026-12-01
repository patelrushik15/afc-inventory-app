FactoryBot.define do
  factory :meal_service, class: "MealService" do
    served_at { Time.utc(2000, 1, 1) }
    diners_main { 1 }
    diners_alternative { 1 }
    association :planned_meal, factory: :planned_meal
    association :served_by, factory: :user
  end
end
