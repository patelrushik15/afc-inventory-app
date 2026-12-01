class CreateRecipeIngredients < ActiveRecord::Migration[8.1]
  def change
    create_table "recipe_ingredients", id: :uuid, default: -> { "uuidv7()" } do |t|
      t.decimal "quantity", null: false
      t.string "unit"
      t.uuid "recipe_id", null: false
      t.uuid "supply_item_id", null: false
      t.timestamps null: false
      t.index ["recipe_id"], name: "index_recipe_ingredients_on_recipe_id"
      t.index ["supply_item_id"], name: "index_recipe_ingredients_on_supply_item_id"
    end
  end
end
