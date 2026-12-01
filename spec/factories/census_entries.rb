FactoryBot.define do
  factory :census_entry, class: "CensusEntry" do
    resident_count { 1 }
    association :home, factory: :home
    association :recorded_by, factory: :user
  end
end
