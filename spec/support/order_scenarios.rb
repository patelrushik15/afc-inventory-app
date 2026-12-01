# Scenarios from the implementation notes for shopping list generation and order receipt.
module OrderScenarios
  MapleWeek = Struct.new(:owner, :home, :weekly_menu, :shopping_list, :items, :stock, :recipes, :planned_meals)
  BirchOrder = Struct.new(:owner, :home, :shopping_list, :purchase_order, :items, :stock, :lines)

  # Maple House, week of Dec 7, 2026, as the development seeds hold it: census 5 (Nov 1), five planned meals,
  # and the home's stock levels and ordering rules.
  def maple_week(week_of: Date.new(2026, 12, 7))
    owner = create(:user, name: "Dana Okafor")
    home = create(:home, owner:, name: "Maple House")
    item = ->(name, unit, storage_type = "pantry") { create(:supply_item, owner:, name:, unit:, storage_type:) }
    items = {
      oats: item.call("Rolled oats", "lb"),
      rice: item.call("Long-grain rice", "lb"),
      beans: item.call("Canned black beans", "can"),
      pasta: item.call("Whole wheat pasta", "lb"),
      milk: item.call("Whole milk", "gallon", "refrigerated"),
      eggs: item.call("Large eggs", "dozen", "refrigerated"),
      cheddar: item.call("Cheddar cheese", "lb", "refrigerated"),
      vegetables: item.call("Frozen mixed vegetables", "lb", "frozen"),
      turkey: item.call("Frozen ground turkey", "lb", "frozen"),
      detergent: item.call("Laundry detergent", "bottle", "household"),
      paper_towels: item.call("Paper towels", "roll", "household")
    }
    rules = {
      oats: {on_hand: 3, buffer_quantity: 2, pack_size: 5},
      milk: {on_hand: 1, buffer_quantity: 1, pack_size: 1},
      eggs: {on_hand: 2, buffer_quantity: 1, pack_size: 1},
      turkey: {on_hand: 1, buffer_quantity: 2, pack_size: 1, minimum_order_quantity: 2},
      beans: {on_hand: 10, buffer_quantity: 3, pack_size: 6, minimum_order_quantity: 6},
      vegetables: {on_hand: 2, buffer_quantity: 1, pack_size: 2},
      detergent: {on_hand: 1, buffer_quantity: 1, pack_size: 1, expected_weekly_usage: BigDecimal("0.5")},
      rice: {on_hand: 4, buffer_quantity: 2, pack_size: 10},
      cheddar: {on_hand: 2, buffer_quantity: 1, pack_size: 1},
      pasta: {on_hand: 3, buffer_quantity: 1, pack_size: 1},
      paper_towels: {on_hand: 8, buffer_quantity: 6, pack_size: 12, expected_weekly_usage: 6}
    }
    stock = rules.to_h { |key, attributes| [key, create(:stock_level, home:, supply_item: items.fetch(key), **attributes)] }

    recipe = lambda do |name, servings, ingredients|
      create(:recipe, created_by: owner, name:, servings:).tap do |record|
        ingredients.each { |key, quantity| create(:recipe_ingredient, recipe: record, supply_item: items.fetch(key), quantity: BigDecimal(quantity.to_s)) }
      end
    end
    recipes = {
      oats: recipe.call("Overnight oats", 6, oats: "1.5", milk: "0.5"),
      scramble: recipe.call("Veggie scrambled eggs", 6, eggs: 1, vegetables: "0.5", cheddar: "0.25"),
      bowls: recipe.call("Black bean and rice bowls", 6, rice: "1.5", beans: 2, cheddar: "0.25"),
      mild_chili: recipe.call("Turkey chili (Maple, mild)", 8, turkey: 2, beans: 2, vegetables: "1.5"),
      pasta_bake: recipe.call("Cheesy pasta bake", 8, pasta: 1, cheddar: "0.75", milk: "0.25")
    }

    create(:census_entry, home:, recorded_by: owner, resident_count: 5, effective_on: Date.new(2026, 11, 1))
    weekly_menu = create(:weekly_menu, home:, week_of:)
    meal = ->(day, slot, main, alternative) { create(:planned_meal, weekly_menu:, day:, meal: slot, main_recipe: recipes.fetch(main), alternative_recipe: recipes.fetch(alternative)) }
    planned_meals = {
      monday_breakfast: meal.call("monday", "breakfast", :oats, :scramble),
      monday_lunch: meal.call("monday", "lunch", :bowls, :pasta_bake),
      monday_dinner: meal.call("monday", "dinner", :mild_chili, :pasta_bake),
      tuesday_breakfast: meal.call("tuesday", "breakfast", :scramble, :oats),
      tuesday_dinner: meal.call("tuesday", "dinner", :pasta_bake, :scramble)
    }
    shopping_list = create(:shopping_list, home:, week_of:)
    MapleWeek.new(owner:, home:, weekly_menu:, shopping_list:, items:, stock:, recipes:, planned_meals:)
  end

  # Birch House's placed order for the week of Dec 7: dish soap 2 (on hand 0) and rice 10 (on hand 5).
  # rice_received: 10 makes it the seeded partially received order.
  def birch_order(rice_received: 0)
    owner = create(:user, name: "Dana Okafor")
    home = create(:home, owner:, name: "Birch House")
    items = {
      dish_soap: create(:supply_item, owner:, name: "Dish soap", unit: "bottle", storage_type: "household"),
      rice: create(:supply_item, owner:, name: "Long-grain rice", unit: "lb"),
      paper_towels: create(:supply_item, owner:, name: "Paper towels", unit: "roll", storage_type: "household")
    }
    stock = {
      dish_soap: create(:stock_level, home:, supply_item: items[:dish_soap], on_hand: 0, buffer_quantity: 1),
      rice: create(:stock_level, home:, supply_item: items[:rice], on_hand: 5, buffer_quantity: 2, pack_size: 10)
    }
    shopping_list = create(:shopping_list, home:, week_of: Date.new(2026, 12, 7))
    lines = {
      dish_soap: create(:shopping_list_line, shopping_list:, supply_item: items[:dish_soap], quantity_needed: 2,
        on_hand_at_generation: 0, packs_to_order: 2, order_quantity: 2),
      rice: create(:shopping_list_line, shopping_list:, supply_item: items[:rice], quantity_needed: 10,
        on_hand_at_generation: 0, packs_to_order: 1, order_quantity: 10, received_quantity: rice_received)
    }
    shopping_list.approve!
    purchase_order = shopping_list.purchase_order
    purchase_order.place!
    purchase_order.receive_part! if rice_received.positive?
    BirchOrder.new(owner:, home:, shopping_list:, purchase_order:, items:, stock:, lines:)
  end
end

RSpec.configure do |config|
  config.include OrderScenarios
end
