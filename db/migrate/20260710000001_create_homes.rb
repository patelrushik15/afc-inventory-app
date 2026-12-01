class CreateHomes < ActiveRecord::Migration[8.1]
  def change
    create_table "homes", id: :uuid, default: -> { "uuidv7()" } do |t|
      t.string "name", null: false
      t.uuid "owner_id", null: false
      t.timestamps null: false
      t.index ["owner_id"], name: "index_homes_on_owner_id"
    end
  end
end
