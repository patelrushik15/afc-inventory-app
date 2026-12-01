FactoryBot.define do
  factory :membership, class: "Membership" do
    role { "caregiver" }
    association :home, factory: :home
    association :user, factory: :user
  end
end
