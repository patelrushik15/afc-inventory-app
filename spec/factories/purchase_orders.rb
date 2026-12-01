FactoryBot.define do
  factory :purchase_order, class: "PurchaseOrder" do
    association :home, factory: :home
    association :shopping_list, factory: :shopping_list
  end
end
