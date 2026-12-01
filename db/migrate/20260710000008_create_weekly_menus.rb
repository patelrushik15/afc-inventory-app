class CreateWeeklyMenus < ActiveRecord::Migration[8.1]
  def change
    create_table "weekly_menus", id: :uuid, default: -> { "uuidv7()" } do |t|
      t.date "week_of", null: false
      t.uuid "home_id", null: false
      t.uuid "standard_week_id"
      t.timestamps null: false
      t.index ["standard_week_id"], name: "index_weekly_menus_on_standard_week_id"
      t.index ["week_of", "id"], name: "index_weekly_menus_on_week_of_and_id"
      t.index ["home_id", "week_of"], name: "index_weekly_menus_on_home_id_and_week_of", unique: true
    end
  end
end
