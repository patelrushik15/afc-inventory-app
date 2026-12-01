FactoryBot.define do
  factory :stock_level, class: "StockLevel" do
    association :home, factory: :home
    association :supply_item, factory: :supply_item
  end
end
