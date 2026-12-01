FactoryBot.define do
  factory :supply_item, class: "SupplyItem" do
    sequence(:name) { |n| "name_#{n}" }
    storage_type { "pantry" }
    unit { "unit" }
    association :owner, factory: :user
  end
end
