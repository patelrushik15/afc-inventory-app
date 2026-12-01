FactoryBot.define do
  factory :shopping_list, class: "ShoppingList" do
    sequence(:week_of) { |n| Date.new(2000, 1, 1, Date::GREGORIAN) + (n - 1) }
    association :home, factory: :home
  end
end
