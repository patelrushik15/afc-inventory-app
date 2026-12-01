FactoryBot.define do
  factory :shopping_list_line, class: "ShoppingListLine" do
    quantity_needed { BigDecimal("1.0") }
    on_hand_at_generation { BigDecimal("1.0") }
    packs_to_order { 1 }
    order_quantity { BigDecimal("1.0") }
    association :shopping_list, factory: :shopping_list
    association :supply_item, factory: :supply_item
  end
end
