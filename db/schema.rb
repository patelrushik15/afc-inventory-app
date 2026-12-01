# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_07_10_000019) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "census_entries", id: :uuid, default: -> { "uuidv7()" }, force: :cascade do |t|
    t.date "effective_on", null: false
    t.integer "resident_count", null: false
    t.uuid "home_id", null: false
    t.uuid "recorded_by_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["effective_on", "id"], name: "index_census_entries_on_effective_on_and_id"
    t.index ["home_id"], name: "index_census_entries_on_home_id"
    t.index ["recorded_by_id"], name: "index_census_entries_on_recorded_by_id"
  end

  create_table "homes", id: :uuid, default: -> { "uuidv7()" }, force: :cascade do |t|
    t.string "name", null: false
    t.uuid "owner_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["owner_id"], name: "index_homes_on_owner_id"
  end

  create_table "inventory_logs", id: :uuid, default: -> { "uuidv7()" }, force: :cascade do |t|
    t.string "kind", null: false
    t.decimal "quantity", null: false
    t.decimal "cost", precision: 12, scale: 2
    t.date "logged_on", null: false
    t.text "note"
    t.uuid "home_id", null: false
    t.uuid "supply_item_id", null: false
    t.uuid "logged_by_id", null: false
    t.uuid "meal_service_id"
    t.uuid "purchase_order_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["home_id"], name: "index_inventory_logs_on_home_id"
    t.index ["logged_by_id"], name: "index_inventory_logs_on_logged_by_id"
    t.index ["logged_on", "id"], name: "index_inventory_logs_on_logged_on_and_id"
    t.index ["meal_service_id"], name: "index_inventory_logs_on_meal_service_id"
    t.index ["purchase_order_id"], name: "index_inventory_logs_on_purchase_order_id"
    t.index ["supply_item_id"], name: "index_inventory_logs_on_supply_item_id"
  end

  create_table "meal_services", id: :uuid, default: -> { "uuidv7()" }, force: :cascade do |t|
    t.datetime "served_at", null: false
    t.integer "diners_main", null: false
    t.integer "diners_alternative", null: false
    t.text "note"
    t.uuid "planned_meal_id", null: false
    t.uuid "served_by_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["planned_meal_id"], name: "index_meal_services_on_planned_meal_id", unique: true
    t.index ["served_by_id"], name: "index_meal_services_on_served_by_id"
  end

  create_table "memberships", id: :uuid, default: -> { "uuidv7()" }, force: :cascade do |t|
    t.string "role", null: false
    t.uuid "home_id", null: false
    t.uuid "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["home_id", "user_id"], name: "index_memberships_on_home_id_and_user_id", unique: true
    t.index ["user_id"], name: "index_memberships_on_user_id"
  end

  create_table "menu_change_requests", id: :uuid, default: -> { "uuidv7()" }, force: :cascade do |t|
    t.text "reason", null: false
    t.string "status", null: false
    t.datetime "decided_at"
    t.uuid "planned_meal_id", null: false
    t.uuid "requested_by_id", null: false
    t.uuid "proposed_main_recipe_id"
    t.uuid "proposed_alternative_recipe_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["planned_meal_id"], name: "index_menu_change_requests_on_planned_meal_id"
    t.index ["proposed_alternative_recipe_id"], name: "index_menu_change_requests_on_proposed_alternative_recipe_id"
    t.index ["proposed_main_recipe_id"], name: "index_menu_change_requests_on_proposed_main_recipe_id"
    t.index ["requested_by_id"], name: "index_menu_change_requests_on_requested_by_id"
  end

  create_table "planned_meals", id: :uuid, default: -> { "uuidv7()" }, force: :cascade do |t|
    t.string "day", null: false
    t.string "meal", null: false
    t.uuid "weekly_menu_id", null: false
    t.uuid "main_recipe_id", null: false
    t.uuid "alternative_recipe_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["alternative_recipe_id"], name: "index_planned_meals_on_alternative_recipe_id"
    t.index ["main_recipe_id"], name: "index_planned_meals_on_main_recipe_id"
    t.index ["weekly_menu_id", "day", "meal"], name: "index_planned_meals_on_weekly_menu_id_and_day_and_meal", unique: true
  end

  create_table "purchase_orders", id: :uuid, default: -> { "uuidv7()" }, force: :cascade do |t|
    t.string "status", null: false
    t.datetime "placed_at"
    t.datetime "received_at"
    t.datetime "cancelled_at"
    t.text "cancel_reason"
    t.uuid "home_id", null: false
    t.uuid "shopping_list_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at", "id"], name: "index_purchase_orders_on_created_at_and_id"
    t.index ["home_id"], name: "index_purchase_orders_on_home_id"
    t.index ["shopping_list_id"], name: "index_purchase_orders_on_shopping_list_id", unique: true
  end

  create_table "recipe_ingredients", id: :uuid, default: -> { "uuidv7()" }, force: :cascade do |t|
    t.decimal "quantity", null: false
    t.string "unit"
    t.uuid "recipe_id", null: false
    t.uuid "supply_item_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["recipe_id"], name: "index_recipe_ingredients_on_recipe_id"
    t.index ["supply_item_id"], name: "index_recipe_ingredients_on_supply_item_id"
  end

  create_table "recipes", id: :uuid, default: -> { "uuidv7()" }, force: :cascade do |t|
    t.string "name", null: false
    t.string "meal_type"
    t.integer "servings", null: false
    t.text "instructions"
    t.string "source_url"
    t.uuid "home_id"
    t.uuid "based_on_id"
    t.uuid "created_by_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["based_on_id"], name: "index_recipes_on_based_on_id"
    t.index ["created_by_id"], name: "index_recipes_on_created_by_id"
    t.index ["home_id"], name: "index_recipes_on_home_id"
  end

  create_table "shopping_list_lines", id: :uuid, default: -> { "uuidv7()" }, force: :cascade do |t|
    t.decimal "quantity_needed", null: false
    t.decimal "on_hand_at_generation", null: false
    t.integer "packs_to_order", null: false
    t.decimal "order_quantity", null: false
    t.decimal "received_quantity", default: "0.0", null: false
    t.uuid "shopping_list_id", null: false
    t.uuid "supply_item_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["shopping_list_id", "supply_item_id"], name: "idx_on_shopping_list_id_supply_item_id_0a36c1927f", unique: true
    t.index ["supply_item_id"], name: "index_shopping_list_lines_on_supply_item_id"
  end

  create_table "shopping_lists", id: :uuid, default: -> { "uuidv7()" }, force: :cascade do |t|
    t.date "week_of", null: false
    t.string "status", null: false
    t.datetime "approved_at"
    t.uuid "home_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["home_id", "week_of"], name: "index_shopping_lists_on_home_id_and_week_of", unique: true
    t.index ["week_of", "id"], name: "index_shopping_lists_on_week_of_and_id"
  end

  create_table "standard_meals", id: :uuid, default: -> { "uuidv7()" }, force: :cascade do |t|
    t.string "day", null: false
    t.string "meal", null: false
    t.uuid "standard_week_id", null: false
    t.uuid "main_recipe_id", null: false
    t.uuid "alternative_recipe_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["alternative_recipe_id"], name: "index_standard_meals_on_alternative_recipe_id"
    t.index ["main_recipe_id"], name: "index_standard_meals_on_main_recipe_id"
    t.index ["standard_week_id", "day", "meal"], name: "index_standard_meals_on_standard_week_id_and_day_and_meal", unique: true
  end

  create_table "standard_weeks", id: :uuid, default: -> { "uuidv7()" }, force: :cascade do |t|
    t.string "name", null: false
    t.integer "week_number", null: false
    t.uuid "owner_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["owner_id", "week_number"], name: "index_standard_weeks_on_owner_id_and_week_number", unique: true
    t.index ["week_number", "id"], name: "index_standard_weeks_on_week_number_and_id"
  end

  create_table "stock_levels", id: :uuid, default: -> { "uuidv7()" }, force: :cascade do |t|
    t.decimal "on_hand", default: "0.0", null: false
    t.decimal "buffer_quantity", default: "0.0", null: false
    t.decimal "pack_size", default: "1.0", null: false
    t.decimal "minimum_order_quantity"
    t.decimal "expected_weekly_usage"
    t.uuid "home_id", null: false
    t.uuid "supply_item_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["home_id", "supply_item_id"], name: "index_stock_levels_on_home_id_and_supply_item_id", unique: true
    t.index ["supply_item_id"], name: "index_stock_levels_on_supply_item_id"
  end

  create_table "supply_items", id: :uuid, default: -> { "uuidv7()" }, force: :cascade do |t|
    t.string "name", null: false
    t.string "storage_type", null: false
    t.string "unit", null: false
    t.text "notes", default: "Food and household supplies only. Never medications."
    t.uuid "owner_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["owner_id", "name"], name: "index_supply_items_on_owner_id_and_name", unique: true
  end

  create_table "user_lockouts", id: :uuid, default: nil, force: :cascade do |t|
    t.string "key", null: false
    t.datetime "deadline", null: false
    t.datetime "email_last_sent"
  end

  create_table "user_login_failures", id: :uuid, default: nil, force: :cascade do |t|
    t.integer "number", default: 1, null: false
  end

  create_table "user_password_hashes", id: :uuid, default: nil, force: :cascade do |t|
    t.string "password_hash", null: false
  end

  create_table "user_password_reset_keys", id: :uuid, default: nil, force: :cascade do |t|
    t.string "key", null: false
    t.datetime "deadline", null: false
    t.datetime "email_last_sent", default: -> { "CURRENT_TIMESTAMP" }, null: false
  end

  create_table "user_remember_keys", id: :uuid, default: nil, force: :cascade do |t|
    t.string "key", null: false
    t.datetime "deadline", null: false
  end

  create_table "users", id: :uuid, default: -> { "uuidv7()" }, force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "email", limit: 254, null: false
    t.integer "account_status", default: 2, null: false
    t.index ["email"], name: "users_email_unique", unique: true
    t.check_constraint "account_status = ANY (ARRAY[1, 2])", name: "users_account_status_allowed"
    t.check_constraint "email::text = lower(btrim(email::text))", name: "users_email_canonical"
  end

  create_table "weekly_menus", id: :uuid, default: -> { "uuidv7()" }, force: :cascade do |t|
    t.date "week_of", null: false
    t.uuid "home_id", null: false
    t.uuid "standard_week_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["home_id", "week_of"], name: "index_weekly_menus_on_home_id_and_week_of", unique: true
    t.index ["standard_week_id"], name: "index_weekly_menus_on_standard_week_id"
    t.index ["week_of", "id"], name: "index_weekly_menus_on_week_of_and_id"
  end

  add_foreign_key "census_entries", "homes"
  add_foreign_key "census_entries", "users", column: "recorded_by_id"
  add_foreign_key "homes", "users", column: "owner_id"
  add_foreign_key "inventory_logs", "homes"
  add_foreign_key "inventory_logs", "meal_services"
  add_foreign_key "inventory_logs", "purchase_orders"
  add_foreign_key "inventory_logs", "supply_items"
  add_foreign_key "inventory_logs", "users", column: "logged_by_id"
  add_foreign_key "meal_services", "planned_meals"
  add_foreign_key "meal_services", "users", column: "served_by_id"
  add_foreign_key "memberships", "homes"
  add_foreign_key "memberships", "users"
  add_foreign_key "menu_change_requests", "planned_meals"
  add_foreign_key "menu_change_requests", "recipes", column: "proposed_alternative_recipe_id"
  add_foreign_key "menu_change_requests", "recipes", column: "proposed_main_recipe_id"
  add_foreign_key "menu_change_requests", "users", column: "requested_by_id"
  add_foreign_key "planned_meals", "recipes", column: "alternative_recipe_id"
  add_foreign_key "planned_meals", "recipes", column: "main_recipe_id"
  add_foreign_key "planned_meals", "weekly_menus"
  add_foreign_key "purchase_orders", "homes"
  add_foreign_key "purchase_orders", "shopping_lists"
  add_foreign_key "recipe_ingredients", "recipes"
  add_foreign_key "recipe_ingredients", "supply_items"
  add_foreign_key "recipes", "homes"
  add_foreign_key "recipes", "recipes", column: "based_on_id"
  add_foreign_key "recipes", "users", column: "created_by_id"
  add_foreign_key "shopping_list_lines", "shopping_lists"
  add_foreign_key "shopping_list_lines", "supply_items"
  add_foreign_key "shopping_lists", "homes"
  add_foreign_key "standard_meals", "recipes", column: "alternative_recipe_id"
  add_foreign_key "standard_meals", "recipes", column: "main_recipe_id"
  add_foreign_key "standard_meals", "standard_weeks"
  add_foreign_key "standard_weeks", "users", column: "owner_id"
  add_foreign_key "stock_levels", "homes"
  add_foreign_key "stock_levels", "supply_items"
  add_foreign_key "supply_items", "users", column: "owner_id"
  add_foreign_key "user_lockouts", "users", column: "id", name: "user_lockouts_users_fk", on_delete: :cascade
  add_foreign_key "user_login_failures", "users", column: "id", name: "user_login_failures_users_fk", on_delete: :cascade
  add_foreign_key "user_password_hashes", "users", column: "id", name: "user_password_hashes_users_fk", on_delete: :cascade
  add_foreign_key "user_password_reset_keys", "users", column: "id", name: "user_password_reset_keys_users_fk", on_delete: :cascade
  add_foreign_key "user_remember_keys", "users", column: "id", name: "user_remember_keys_users_fk", on_delete: :cascade
  add_foreign_key "weekly_menus", "homes"
  add_foreign_key "weekly_menus", "standard_weeks"
end
