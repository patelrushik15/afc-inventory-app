FactoryBot.define do
  factory :menu_change_request, class: "MenuChangeRequest" do
    reason { "reason" }
    association :planned_meal, factory: :planned_meal
    association :requested_by, factory: :user
    # menu_change_request.proposes_a_recipe needs a main or alternative recipe.
    association :proposed_main_recipe, factory: :recipe
  end
end
