class CreateShoppingListLines < ActiveRecord::Migration[8.1]
  def change
    create_table "shopping_list_lines", id: :uuid, default: -> { "uuidv7()" } do |t|
      t.decimal "quantity_needed", null: false
      t.decimal "on_hand_at_generation", null: false
      t.integer "packs_to_order", null: false
      t.decimal "order_quantity", null: false
      t.decimal "received_quantity", default: "0.0", null: false
      t.uuid "shopping_list_id", null: false
      t.uuid "supply_item_id", null: false
      t.timestamps null: false
      t.index ["supply_item_id"], name: "index_shopping_list_lines_on_supply_item_id"
      t.index ["shopping_list_id", "supply_item_id"], name: "idx_on_shopping_list_id_supply_item_id_0a36c1927f", unique: true
    end
  end
end
