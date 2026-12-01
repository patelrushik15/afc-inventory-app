class CreateInventoryLogs < ActiveRecord::Migration[8.1]
  def change
    create_table "inventory_logs", id: :uuid, default: -> { "uuidv7()" } do |t|
      t.string "kind", null: false
      t.decimal "quantity", null: false
      t.decimal "cost", precision: 12, scale: 2
      t.date "logged_on", null: false
      t.text "note"
      t.uuid "home_id", null: false
      t.uuid "supply_item_id", null: false
      t.uuid "logged_by_id", null: false
      t.uuid "meal_service_id"
      t.uuid "purchase_order_id"
      t.timestamps null: false
      t.index ["home_id"], name: "index_inventory_logs_on_home_id"
      t.index ["supply_item_id"], name: "index_inventory_logs_on_supply_item_id"
      t.index ["logged_by_id"], name: "index_inventory_logs_on_logged_by_id"
      t.index ["meal_service_id"], name: "index_inventory_logs_on_meal_service_id"
      t.index ["purchase_order_id"], name: "index_inventory_logs_on_purchase_order_id"
      t.index ["logged_on", "id"], name: "index_inventory_logs_on_logged_on_and_id"
    end
  end
end
