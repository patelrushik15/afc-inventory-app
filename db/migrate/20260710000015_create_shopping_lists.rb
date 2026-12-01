class CreateShoppingLists < ActiveRecord::Migration[8.1]
  def change
    create_table "shopping_lists", id: :uuid, default: -> { "uuidv7()" } do |t|
      t.date "week_of", null: false
      t.string "status", null: false
      t.datetime "approved_at"
      t.uuid "home_id", null: false
      t.timestamps null: false
      t.index ["week_of", "id"], name: "index_shopping_lists_on_week_of_and_id"
      t.index ["home_id", "week_of"], name: "index_shopping_lists_on_home_id_and_week_of", unique: true
    end
  end
end
