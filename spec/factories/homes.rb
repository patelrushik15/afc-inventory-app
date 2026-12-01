FactoryBot.define do
  factory :home, class: "Home" do
    name { "name" }
    association :owner, factory: :user
  end
end
