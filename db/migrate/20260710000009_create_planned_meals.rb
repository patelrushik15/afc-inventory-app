class CreatePlannedMeals < ActiveRecord::Migration[8.1]
  def change
    create_table "planned_meals", id: :uuid, default: -> { "uuidv7()" } do |t|
      t.string "day", null: false
      t.string "meal", null: false
      t.uuid "weekly_menu_id", null: false
      t.uuid "main_recipe_id", null: false
      t.uuid "alternative_recipe_id", null: false
      t.timestamps null: false
      t.index ["main_recipe_id"], name: "index_planned_meals_on_main_recipe_id"
      t.index ["alternative_recipe_id"], name: "index_planned_meals_on_alternative_recipe_id"
      t.index ["weekly_menu_id", "day", "meal"], name: "index_planned_meals_on_weekly_menu_id_and_day_and_meal", unique: true
    end
  end
end
