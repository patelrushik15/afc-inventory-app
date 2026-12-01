class CreateCensusEntries < ActiveRecord::Migration[8.1]
  def change
    create_table "census_entries", id: :uuid, default: -> { "uuidv7()" } do |t|
      t.date "effective_on", null: false
      t.integer "resident_count", null: false
      t.uuid "home_id", null: false
      t.uuid "recorded_by_id", null: false
      t.timestamps null: false
      t.index ["home_id"], name: "index_census_entries_on_home_id"
      t.index ["recorded_by_id"], name: "index_census_entries_on_recorded_by_id"
      t.index ["effective_on", "id"], name: "index_census_entries_on_effective_on_and_id"
    end
  end
end
