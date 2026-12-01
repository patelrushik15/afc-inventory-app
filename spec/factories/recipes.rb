FactoryBot.define do
  factory :recipe, class: "Recipe" do
    name { "name" }
    servings { 1 }
    association :created_by, factory: :user
  end
end
