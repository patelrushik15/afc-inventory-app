class CreatePurchaseOrders < ActiveRecord::Migration[8.1]
  def change
    create_table "purchase_orders", id: :uuid, default: -> { "uuidv7()" } do |t|
      t.string "status", null: false
      t.datetime "placed_at"
      t.datetime "received_at"
      t.datetime "cancelled_at"
      t.text "cancel_reason"
      t.uuid "home_id", null: false
      t.uuid "shopping_list_id", null: false
      t.timestamps null: false
      t.index ["home_id"], name: "index_purchase_orders_on_home_id"
      t.index ["shopping_list_id"], name: "index_purchase_orders_on_shopping_list_id", unique: true
      t.index ["created_at", "id"], name: "index_purchase_orders_on_created_at_and_id"
    end
  end
end
