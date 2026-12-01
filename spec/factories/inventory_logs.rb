FactoryBot.define do
  factory :inventory_log, class: "InventoryLog" do
    kind { "used" }
    quantity { BigDecimal("1.0") }
    association :home, factory: :home
    association :supply_item, factory: :supply_item
    association :logged_by, factory: :user

    # Saving a Used log lowers the home's on hand and is refused when too little is on hand, so give
    # the item enough stock to cover it unless the example sets up a stock level itself.
    before(:create) do |inventory_log|
      next unless inventory_log.used? && inventory_log.home && inventory_log.supply_item

      StockLevel.find_or_create_by!(home: inventory_log.home, supply_item: inventory_log.supply_item) do |stock_level|
        stock_level.on_hand = inventory_log.quantity
      end
    end
  end
end
