class CreateStandardWeeks < ActiveRecord::Migration[8.1]
  def change
    create_table "standard_weeks", id: :uuid, default: -> { "uuidv7()" } do |t|
      t.string "name", null: false
      t.integer "week_number", null: false
      t.uuid "owner_id", null: false
      t.timestamps null: false
      t.index ["week_number", "id"], name: "index_standard_weeks_on_week_number_and_id"
      t.index ["owner_id", "week_number"], name: "index_standard_weeks_on_owner_id_and_week_number", unique: true
    end
  end
end
