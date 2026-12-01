class CreateMemberships < ActiveRecord::Migration[8.1]
  def change
    create_table "memberships", id: :uuid, default: -> { "uuidv7()" } do |t|
      t.string "role", null: false
      t.uuid "home_id", null: false
      t.uuid "user_id", null: false
      t.timestamps null: false
      t.index ["user_id"], name: "index_memberships_on_user_id"
      t.index ["home_id", "user_id"], name: "index_memberships_on_home_id_and_user_id", unique: true
    end
  end
end
