FactoryBot.define do
  factory :user, class: "User" do
    name { "name" }
    sequence(:email) { |n| "person#{n}@example.com" }
    password { "a sufficiently long password" }
    account_status { 2 }
  end
end
