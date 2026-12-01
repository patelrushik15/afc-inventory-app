class AddUserAccountAuthentication < ActiveRecord::Migration[8.1]
  def change
    add_column "users", "email", :string, limit: 254, null: false
    add_column "users", "account_status", :integer, null: false, default: 2

    add_check_constraint "users", "email = LOWER(BTRIM(email))",
      name: "users_email_canonical"
    add_check_constraint "users", "account_status IN (1, 2)",
      name: "users_account_status_allowed"
    add_index "users", "email", unique: true,
      name: "users_email_unique"

    create_table "user_password_hashes", id: false do |t|
      t.uuid :id, null: false, primary_key: true
      t.string :password_hash, null: false
      t.foreign_key "users", column: :id, on_delete: :cascade,
        name: "user_password_hashes_users_fk"
    end

    create_table "user_password_reset_keys", id: false do |t|
      t.uuid :id, null: false, primary_key: true
      t.string :key, null: false
      t.datetime :deadline, null: false
      t.datetime :email_last_sent, null: false, default: -> { "CURRENT_TIMESTAMP" }
      t.foreign_key "users", column: :id, on_delete: :cascade,
        name: "user_password_reset_keys_users_fk"
    end

    create_table "user_login_failures", id: false do |t|
      t.uuid :id, null: false, primary_key: true
      t.integer :number, null: false, default: 1
      t.foreign_key "users", column: :id, on_delete: :cascade,
        name: "user_login_failures_users_fk"
    end

    create_table "user_lockouts", id: false do |t|
      t.uuid :id, null: false, primary_key: true
      t.string :key, null: false
      t.datetime :deadline, null: false
      t.datetime :email_last_sent
      t.foreign_key "users", column: :id, on_delete: :cascade,
        name: "user_lockouts_users_fk"
    end

    create_table "user_remember_keys", id: false do |t|
      t.uuid :id, null: false, primary_key: true
      t.string :key, null: false
      t.datetime :deadline, null: false
      t.foreign_key "users", column: :id, on_delete: :cascade,
        name: "user_remember_keys_users_fk"
    end
  end
end
