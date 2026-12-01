FactoryBot.define do
  factory :standard_week, class: "StandardWeek" do
    name { "name" }
    sequence(:week_number) { |n| n }
    association :owner, factory: :user
  end
end
