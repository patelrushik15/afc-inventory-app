class CreateStockLevels < ActiveRecord::Migration[8.1]
  def change
    create_table "stock_levels", id: :uuid, default: -> { "uuidv7()" } do |t|
      t.decimal "on_hand", default: "0.0", null: false
      t.decimal "buffer_quantity", default: "0.0", null: false
      t.decimal "pack_size", default: "1.0", null: false
      t.decimal "minimum_order_quantity"
      t.decimal "expected_weekly_usage"
      t.uuid "home_id", null: false
      t.uuid "supply_item_id", null: false
      t.timestamps null: false
      t.index ["supply_item_id"], name: "index_stock_levels_on_supply_item_id"
      t.index ["home_id", "supply_item_id"], name: "index_stock_levels_on_home_id_and_supply_item_id", unique: true
    end
  end
end
