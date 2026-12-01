require "bigdecimal"
require "date"
require "time"

dana = User.find_or_initialize_by(email: "dana@example.com")
dana.assign_attributes(name: "Dana Okafor", account_status: 2)
dana.password = "a development passphrase" if dana.new_record? || !dana.password?
dana.save!

carlos = User.find_or_initialize_by(email: "carlos@example.com")
carlos.assign_attributes(name: "Carlos Rivera", account_status: 2)
carlos.password = "a development passphrase" if carlos.new_record? || !carlos.password?
carlos.save!

priya = User.find_or_initialize_by(email: "priya@example.com")
priya.assign_attributes(name: "Priya Shah", account_status: 2)
priya.password = "a development passphrase" if priya.new_record? || !priya.password?
priya.save!

marcus = User.find_or_initialize_by(email: "marcus@example.com")
marcus.assign_attributes(name: "Marcus Lee", account_status: 2)
marcus.password = "a development passphrase" if marcus.new_record? || !marcus.password?
marcus.save!

maple = Home.find_or_create_by!(name: "Maple House", owner: dana)

birch = Home.find_or_create_by!(name: "Birch House", owner: dana)

rolled_oats = SupplyItem.find_or_create_by!(owner: dana, name: "Rolled oats") do |supply_item|
  supply_item.storage_type = "pantry"
  supply_item.unit = "lb"
  supply_item.notes = "Food and household supplies only. Never medications."
end

rice = SupplyItem.find_or_create_by!(owner: dana, name: "Long-grain rice") do |supply_item|
  supply_item.storage_type = "pantry"
  supply_item.unit = "lb"
  supply_item.notes = "Food and household supplies only. Never medications."
end

black_beans = SupplyItem.find_or_create_by!(owner: dana, name: "Canned black beans") do |supply_item|
  supply_item.storage_type = "pantry"
  supply_item.unit = "can"
  supply_item.notes = "Food and household supplies only. Never medications."
end

pasta = SupplyItem.find_or_create_by!(owner: dana, name: "Whole wheat pasta") do |supply_item|
  supply_item.storage_type = "pantry"
  supply_item.unit = "lb"
  supply_item.notes = "Food and household supplies only. Never medications."
end

milk = SupplyItem.find_or_create_by!(owner: dana, name: "Whole milk") do |supply_item|
  supply_item.storage_type = "refrigerated"
  supply_item.unit = "gallon"
  supply_item.notes = "Food and household supplies only. Never medications."
end

eggs = SupplyItem.find_or_create_by!(owner: dana, name: "Large eggs") do |supply_item|
  supply_item.storage_type = "refrigerated"
  supply_item.unit = "dozen"
  supply_item.notes = "Food and household supplies only. Never medications."
end

cheddar = SupplyItem.find_or_create_by!(owner: dana, name: "Cheddar cheese") do |supply_item|
  supply_item.storage_type = "refrigerated"
  supply_item.unit = "lb"
  supply_item.notes = "Food and household supplies only. Never medications."
end

mixed_vegetables = SupplyItem.find_or_create_by!(owner: dana, name: "Frozen mixed vegetables") do |supply_item|
  supply_item.storage_type = "frozen"
  supply_item.unit = "lb"
  supply_item.notes = "Food and household supplies only. Never medications."
end

ground_turkey = SupplyItem.find_or_create_by!(owner: dana, name: "Frozen ground turkey") do |supply_item|
  supply_item.storage_type = "frozen"
  supply_item.unit = "lb"
  supply_item.notes = "Food and household supplies only. Never medications."
end

SupplyItem.find_or_create_by!(owner: dana, name: "Frozen whole grain waffles") do |supply_item|
  supply_item.storage_type = "frozen"
  supply_item.unit = "box"
  supply_item.notes = "Food and household supplies only. Never medications."
end

detergent = SupplyItem.find_or_create_by!(owner: dana, name: "Laundry detergent") do |supply_item|
  supply_item.storage_type = "household"
  supply_item.unit = "bottle"
  supply_item.notes = "Food and household supplies only. Never medications."
end

dish_soap = SupplyItem.find_or_create_by!(owner: dana, name: "Dish soap") do |supply_item|
  supply_item.storage_type = "household"
  supply_item.unit = "bottle"
  supply_item.notes = "Food and household supplies only. Never medications."
end

paper_towels = SupplyItem.find_or_create_by!(owner: dana, name: "Paper towels") do |supply_item|
  supply_item.storage_type = "household"
  supply_item.unit = "roll"
  supply_item.notes = "Food and household supplies only. Never medications."
end

overnight_oats = Recipe.find_or_create_by!(name: "Overnight oats", meal_type: "breakfast", servings: 6, instructions: "Stir oats into milk, cover, and chill overnight. Serve cold or warmed.", created_by: dana)

veggie_scramble = Recipe.find_or_create_by!(name: "Veggie scrambled eggs", meal_type: "breakfast", servings: 6, instructions: "Saute vegetables, add beaten eggs, stir until set, top with cheddar.", created_by: dana)

bean_rice_bowls = Recipe.find_or_create_by!(name: "Black bean and rice bowls", meal_type: "lunch", servings: 6, instructions: "Cook rice. Warm drained beans. Serve beans over rice with cheddar.", created_by: dana)

turkey_chili = Recipe.find_or_create_by!(name: "Turkey chili", meal_type: "dinner", servings: 8, instructions: "Brown turkey, add beans and vegetables, simmer 30 minutes.", created_by: dana)

pasta_bake = Recipe.find_or_create_by!(name: "Cheesy pasta bake", meal_type: "dinner", servings: 8, instructions: "Cook pasta, stir in milk and cheddar, bake 20 minutes at 375 F.", created_by: dana)

week_one = StandardWeek.find_or_create_by!(owner: dana, week_number: 1) do |standard_week|
  standard_week.name = "Week 1"
end

Membership.find_or_create_by!(home: maple, user: carlos) do |membership|
  membership.role = "caregiver"
end

Membership.find_or_create_by!(home: maple, user: priya) do |membership|
  membership.role = "cook"
end

Membership.find_or_create_by!(home: maple, user: marcus) do |membership|
  membership.role = "house_manager"
end

Membership.find_or_create_by!(home: birch, user: marcus) do |membership|
  membership.role = "caregiver"
end

maple_mild_chili = Recipe.find_or_create_by!(name: "Turkey chili (Maple, mild)", meal_type: "dinner", servings: 8, instructions: "As the shared turkey chili, with no chili flakes and extra vegetables.", created_by: priya, home: maple, based_on: turkey_chili)

RecipeIngredient.find_or_create_by!(quantity: BigDecimal("1.5"), unit: "lb", recipe: overnight_oats, supply_item: rolled_oats)

RecipeIngredient.find_or_create_by!(quantity: BigDecimal("0.5"), unit: "gallon", recipe: overnight_oats, supply_item: milk)

RecipeIngredient.find_or_create_by!(quantity: BigDecimal(1), unit: "dozen", recipe: veggie_scramble, supply_item: eggs)

RecipeIngredient.find_or_create_by!(quantity: BigDecimal("0.5"), unit: "lb", recipe: veggie_scramble, supply_item: mixed_vegetables)

RecipeIngredient.find_or_create_by!(quantity: BigDecimal("0.25"), unit: "lb", recipe: veggie_scramble, supply_item: cheddar)

RecipeIngredient.find_or_create_by!(quantity: BigDecimal("1.5"), unit: "lb", recipe: bean_rice_bowls, supply_item: rice)

RecipeIngredient.find_or_create_by!(quantity: BigDecimal(2), unit: "can", recipe: bean_rice_bowls, supply_item: black_beans)

RecipeIngredient.find_or_create_by!(quantity: BigDecimal("0.25"), unit: "lb", recipe: bean_rice_bowls, supply_item: cheddar)

RecipeIngredient.find_or_create_by!(quantity: BigDecimal(2), unit: "lb", recipe: turkey_chili, supply_item: ground_turkey)

RecipeIngredient.find_or_create_by!(quantity: BigDecimal(3), unit: "can", recipe: turkey_chili, supply_item: black_beans)

RecipeIngredient.find_or_create_by!(quantity: BigDecimal(1), unit: "lb", recipe: turkey_chili, supply_item: mixed_vegetables)

RecipeIngredient.find_or_create_by!(quantity: BigDecimal(1), unit: "lb", recipe: pasta_bake, supply_item: pasta)

RecipeIngredient.find_or_create_by!(quantity: BigDecimal("0.75"), unit: "lb", recipe: pasta_bake, supply_item: cheddar)

RecipeIngredient.find_or_create_by!(quantity: BigDecimal("0.25"), unit: "gallon", recipe: pasta_bake, supply_item: milk)

StandardMeal.find_or_create_by!(standard_week: week_one, day: "monday", meal: "breakfast") do |standard_meal|
  standard_meal.main_recipe = overnight_oats
  standard_meal.alternative_recipe = veggie_scramble
end

StandardMeal.find_or_create_by!(standard_week: week_one, day: "monday", meal: "lunch") do |standard_meal|
  standard_meal.main_recipe = bean_rice_bowls
  standard_meal.alternative_recipe = pasta_bake
end

StandardMeal.find_or_create_by!(standard_week: week_one, day: "monday", meal: "dinner") do |standard_meal|
  standard_meal.main_recipe = turkey_chili
  standard_meal.alternative_recipe = pasta_bake
end

StandardMeal.find_or_create_by!(standard_week: week_one, day: "tuesday", meal: "breakfast") do |standard_meal|
  standard_meal.main_recipe = veggie_scramble
  standard_meal.alternative_recipe = overnight_oats
end

StandardMeal.find_or_create_by!(standard_week: week_one, day: "tuesday", meal: "dinner") do |standard_meal|
  standard_meal.main_recipe = pasta_bake
  standard_meal.alternative_recipe = bean_rice_bowls
end

maple_dec_7 = WeeklyMenu.find_or_create_by!(home: maple, week_of: Date.iso8601("2026-12-07")) do |weekly_menu|
  weekly_menu.standard_week = week_one
end

CensusEntry.find_or_create_by!(effective_on: Date.iso8601("2026-11-01"), resident_count: 5, home: maple, recorded_by: marcus)

CensusEntry.find_or_create_by!(effective_on: Date.iso8601("2026-11-01"), resident_count: 4, home: birch, recorded_by: dana)

StockLevel.find_or_create_by!(home: maple, supply_item: rolled_oats) do |stock_level|
  stock_level.on_hand = BigDecimal(3)
  stock_level.buffer_quantity = BigDecimal(2)
  stock_level.pack_size = BigDecimal(5)
end

StockLevel.find_or_create_by!(home: maple, supply_item: milk) do |stock_level|
  stock_level.on_hand = BigDecimal(1)
  stock_level.buffer_quantity = BigDecimal(1)
  stock_level.pack_size = BigDecimal(1)
end

StockLevel.find_or_create_by!(home: maple, supply_item: eggs) do |stock_level|
  stock_level.on_hand = BigDecimal(2)
  stock_level.buffer_quantity = BigDecimal(1)
  stock_level.pack_size = BigDecimal(1)
end

StockLevel.find_or_create_by!(home: maple, supply_item: ground_turkey) do |stock_level|
  stock_level.on_hand = BigDecimal(1)
  stock_level.buffer_quantity = BigDecimal(2)
  stock_level.pack_size = BigDecimal(1)
  stock_level.minimum_order_quantity = BigDecimal(2)
end

StockLevel.find_or_create_by!(home: maple, supply_item: black_beans) do |stock_level|
  stock_level.on_hand = BigDecimal(10)
  stock_level.buffer_quantity = BigDecimal(3)
  stock_level.pack_size = BigDecimal(6)
  stock_level.minimum_order_quantity = BigDecimal(6)
end

StockLevel.find_or_create_by!(home: maple, supply_item: mixed_vegetables) do |stock_level|
  stock_level.on_hand = BigDecimal(2)
  stock_level.buffer_quantity = BigDecimal(1)
  stock_level.pack_size = BigDecimal(2)
end

StockLevel.find_or_create_by!(home: maple, supply_item: detergent) do |stock_level|
  stock_level.on_hand = BigDecimal(1)
  stock_level.buffer_quantity = BigDecimal(1)
  stock_level.pack_size = BigDecimal(1)
  stock_level.expected_weekly_usage = BigDecimal("0.5")
end

StockLevel.find_or_create_by!(home: maple, supply_item: rice) do |stock_level|
  stock_level.on_hand = BigDecimal(4)
  stock_level.buffer_quantity = BigDecimal(2)
  stock_level.pack_size = BigDecimal(10)
end

StockLevel.find_or_create_by!(home: maple, supply_item: cheddar) do |stock_level|
  stock_level.on_hand = BigDecimal(2)
  stock_level.buffer_quantity = BigDecimal(1)
  stock_level.pack_size = BigDecimal(1)
end

StockLevel.find_or_create_by!(home: maple, supply_item: pasta) do |stock_level|
  stock_level.on_hand = BigDecimal(3)
  stock_level.buffer_quantity = BigDecimal(1)
  stock_level.pack_size = BigDecimal(1)
end

StockLevel.find_or_create_by!(home: birch, supply_item: rice) do |stock_level|
  stock_level.on_hand = BigDecimal(5)
  stock_level.buffer_quantity = BigDecimal(2)
  stock_level.pack_size = BigDecimal(10)
end

StockLevel.find_or_create_by!(home: birch, supply_item: dish_soap) do |stock_level|
  stock_level.on_hand = BigDecimal(0)
  stock_level.buffer_quantity = BigDecimal(1)
  stock_level.pack_size = BigDecimal(1)
  stock_level.expected_weekly_usage = BigDecimal(1)
end

StockLevel.find_or_create_by!(home: maple, supply_item: paper_towels) do |stock_level|
  stock_level.on_hand = BigDecimal(8)
  stock_level.buffer_quantity = BigDecimal(6)
  stock_level.pack_size = BigDecimal(12)
  stock_level.expected_weekly_usage = BigDecimal(6)
end

InventoryLog.find_or_create_by!(kind: "used", quantity: BigDecimal(2), logged_on: Date.iso8601("2026-11-24"), note: "Monday chili", home: maple, supply_item: ground_turkey, logged_by: priya)

InventoryLog.find_or_create_by!(kind: "received", quantity: BigDecimal(2), logged_on: Date.iso8601("2026-11-25"), cost: BigDecimal("7.98"), home: maple, supply_item: milk, logged_by: carlos)

InventoryLog.find_or_create_by!(kind: "used", quantity: BigDecimal("1.5"), logged_on: Date.iso8601("2026-11-26"), home: maple, supply_item: rolled_oats, logged_by: carlos)

InventoryLog.find_or_create_by!(kind: "received", quantity: BigDecimal(6), logged_on: Date.iso8601("2026-11-27"), cost: BigDecimal("5.94"), home: maple, supply_item: black_beans, logged_by: marcus)

InventoryLog.find_or_create_by!(kind: "used", quantity: BigDecimal(1), logged_on: Date.iso8601("2026-11-26"), home: birch, supply_item: dish_soap, logged_by: marcus)

InventoryLog.find_or_create_by!(kind: "used", quantity: BigDecimal(1), logged_on: Date.iso8601("2026-12-07"), home: maple, supply_item: detergent, logged_by: marcus)

the_maple_dec_7 = ShoppingList.find_or_create_by!(home: maple, week_of: Date.iso8601("2026-12-07"))

InventoryLog.find_or_create_by!(kind: "received", quantity: BigDecimal(2), cost: BigDecimal("7.58"), logged_on: Date.iso8601("2026-11-28"), home: maple, supply_item: eggs, logged_by: marcus)

InventoryLog.find_or_create_by!(kind: "received", quantity: BigDecimal(10), cost: BigDecimal("12.49"), logged_on: Date.iso8601("2026-12-02"), home: birch, supply_item: rice, logged_by: marcus)

RecipeIngredient.find_or_create_by!(quantity: BigDecimal(2), unit: "lb", recipe: maple_mild_chili, supply_item: ground_turkey)

RecipeIngredient.find_or_create_by!(quantity: BigDecimal(2), unit: "can", recipe: maple_mild_chili, supply_item: black_beans)

RecipeIngredient.find_or_create_by!(quantity: BigDecimal("1.5"), unit: "lb", recipe: maple_mild_chili, supply_item: mixed_vegetables)

PlannedMeal.find_or_create_by!(weekly_menu: maple_dec_7, day: "monday", meal: "breakfast") do |planned_meal|
  planned_meal.main_recipe = overnight_oats
  planned_meal.alternative_recipe = veggie_scramble
end

mon_lunch = PlannedMeal.find_or_create_by!(weekly_menu: maple_dec_7, day: "monday", meal: "lunch") do |planned_meal|
  planned_meal.main_recipe = bean_rice_bowls
  planned_meal.alternative_recipe = pasta_bake
end

mon_dinner = PlannedMeal.find_or_create_by!(weekly_menu: maple_dec_7, day: "monday", meal: "dinner") do |planned_meal|
  planned_meal.main_recipe = maple_mild_chili
  planned_meal.alternative_recipe = pasta_bake
end

PlannedMeal.find_or_create_by!(weekly_menu: maple_dec_7, day: "tuesday", meal: "breakfast") do |planned_meal|
  planned_meal.main_recipe = veggie_scramble
  planned_meal.alternative_recipe = overnight_oats
end

PlannedMeal.find_or_create_by!(weekly_menu: maple_dec_7, day: "tuesday", meal: "dinner") do |planned_meal|
  planned_meal.main_recipe = pasta_bake
  planned_meal.alternative_recipe = veggie_scramble
end

ShoppingListLine.find_or_create_by!(shopping_list: the_maple_dec_7, supply_item: ground_turkey) do |shopping_list_line|
  shopping_list_line.quantity_needed = BigDecimal(1)
  shopping_list_line.on_hand_at_generation = BigDecimal(1)
  shopping_list_line.packs_to_order = 2
  shopping_list_line.order_quantity = BigDecimal(2)
end

ShoppingListLine.find_or_create_by!(shopping_list: the_maple_dec_7, supply_item: milk) do |shopping_list_line|
  shopping_list_line.quantity_needed = BigDecimal("0.6")
  shopping_list_line.on_hand_at_generation = BigDecimal(1)
  shopping_list_line.packs_to_order = 1
  shopping_list_line.order_quantity = BigDecimal(1)
end

ShoppingListLine.find_or_create_by!(shopping_list: the_maple_dec_7, supply_item: mixed_vegetables) do |shopping_list_line|
  shopping_list_line.quantity_needed = BigDecimal("1.25")
  shopping_list_line.on_hand_at_generation = BigDecimal(2)
  shopping_list_line.packs_to_order = 1
  shopping_list_line.order_quantity = BigDecimal(2)
end

MenuChangeRequest.find_or_create_by!(reason: "Residents asked for a meatless dinner on Monday.", planned_meal: mon_dinner, requested_by: carlos, proposed_main_recipe: bean_rice_bowls)

maple_mon_lunch = MealService.find_or_create_by!(planned_meal: mon_lunch) do |meal_service|
  meal_service.served_at = Time.iso8601("2026-12-07T12:05:00-05:00")
  meal_service.diners_main = 4
  meal_service.diners_alternative = 1
  meal_service.served_by = carlos
end

InventoryLog.find_or_create_by!(kind: "used", quantity: BigDecimal(1), logged_on: Date.iso8601("2026-12-07"), note: "Monday lunch served", home: maple, supply_item: rice, logged_by: carlos, meal_service: maple_mon_lunch)

InventoryLog.find_or_create_by!(kind: "used", quantity: BigDecimal("1.33"), logged_on: Date.iso8601("2026-12-07"), note: "Monday lunch served", home: maple, supply_item: black_beans, logged_by: carlos, meal_service: maple_mon_lunch)

InventoryLog.find_or_create_by!(kind: "used", quantity: BigDecimal("0.26"), logged_on: Date.iso8601("2026-12-07"), note: "Monday lunch served", home: maple, supply_item: cheddar, logged_by: carlos, meal_service: maple_mon_lunch)

InventoryLog.find_or_create_by!(kind: "used", quantity: BigDecimal("0.13"), logged_on: Date.iso8601("2026-12-07"), note: "Monday lunch served", home: maple, supply_item: pasta, logged_by: carlos, meal_service: maple_mon_lunch)

InventoryLog.find_or_create_by!(kind: "used", quantity: BigDecimal("0.03"), logged_on: Date.iso8601("2026-12-07"), note: "Monday lunch served", home: maple, supply_item: milk, logged_by: carlos, meal_service: maple_mon_lunch)
