class CreateSupplyItems < ActiveRecord::Migration[8.1]
  def change
    create_table "supply_items", id: :uuid, default: -> { "uuidv7()" } do |t|
      t.string "name", null: false
      t.string "storage_type", null: false
      t.string "unit", null: false
      t.text "notes", default: "Food and household supplies only. Never medications."
      t.uuid "owner_id", null: false
      t.timestamps null: false
      t.index ["owner_id", "name"], name: "index_supply_items_on_owner_id_and_name", unique: true
    end
  end
end
