class CreateMenuChangeRequests < ActiveRecord::Migration[8.1]
  def change
    create_table "menu_change_requests", id: :uuid, default: -> { "uuidv7()" } do |t|
      t.text "reason", null: false
      t.string "status", null: false
      t.datetime "decided_at"
      t.uuid "planned_meal_id", null: false
      t.uuid "requested_by_id", null: false
      t.uuid "proposed_main_recipe_id"
      t.uuid "proposed_alternative_recipe_id"
      t.timestamps null: false
      t.index ["planned_meal_id"], name: "index_menu_change_requests_on_planned_meal_id"
      t.index ["requested_by_id"], name: "index_menu_change_requests_on_requested_by_id"
      t.index ["proposed_main_recipe_id"], name: "index_menu_change_requests_on_proposed_main_recipe_id"
      t.index ["proposed_alternative_recipe_id"], name: "index_menu_change_requests_on_proposed_alternative_recipe_id"
    end
  end
end
