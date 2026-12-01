class CreateRecipes < ActiveRecord::Migration[8.1]
  def change
    create_table "recipes", id: :uuid, default: -> { "uuidv7()" } do |t|
      t.string "name", null: false
      t.string "meal_type"
      t.integer "servings", null: false
      t.text "instructions"
      t.string "source_url"
      t.uuid "home_id"
      t.uuid "based_on_id"
      t.uuid "created_by_id", null: false
      t.timestamps null: false
      t.index ["home_id"], name: "index_recipes_on_home_id"
      t.index ["based_on_id"], name: "index_recipes_on_based_on_id"
      t.index ["created_by_id"], name: "index_recipes_on_created_by_id"
    end
  end
end
