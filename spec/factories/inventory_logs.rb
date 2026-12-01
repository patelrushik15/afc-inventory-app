FactoryBot.define do
  factory :inventory_log, class: "InventoryLog" do
    kind { "used" }
    quantity { BigDecimal("1.0") }
    association :home, factory: :home
    association :supply_item, factory: :supply_item
    association :logged_by, factory: :user
  end
end
