class CreateMealServices < ActiveRecord::Migration[8.1]
  def change
    create_table "meal_services", id: :uuid, default: -> { "uuidv7()" } do |t|
      t.datetime "served_at", null: false
      t.integer "diners_main", null: false
      t.integer "diners_alternative", null: false
      t.text "note"
      t.uuid "planned_meal_id", null: false
      t.uuid "served_by_id", null: false
      t.timestamps null: false
      t.index ["planned_meal_id"], name: "index_meal_services_on_planned_meal_id", unique: true
      t.index ["served_by_id"], name: "index_meal_services_on_served_by_id"
    end
  end
end
