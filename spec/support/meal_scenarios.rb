# Maple House's Monday breakfast from the implementation notes: Overnight oats (6 servings: rolled oats 1.5 lb,
# whole milk 0.5 gallon) with Veggie scrambled eggs (6 servings: large eggs 1 dozen, frozen mixed vegetables
# 0.5 lb, cheddar 0.25 lb) as the alternative, a census of 5, and enough of everything on hand.
module MealScenarios
  MapleBreakfast = Struct.new(:owner, :home, :weekly_menu, :planned_meal, :items, :stock)

  def maple_breakfast(week_of: Date.new(2026, 12, 7), day: "monday", on_hand: {})
    owner = create(:user, name: "Dana Okafor")
    home = create(:home, owner:, name: "Maple House")
    items = {
      oats: create(:supply_item, owner:, name: "Rolled oats", unit: "lb"),
      milk: create(:supply_item, owner:, name: "Whole milk", unit: "gallon"),
      eggs: create(:supply_item, owner:, name: "Large eggs", unit: "dozen"),
      vegetables: create(:supply_item, owner:, name: "Frozen mixed vegetables", unit: "lb"),
      cheddar: create(:supply_item, owner:, name: "Cheddar cheese", unit: "lb"),
      waffles: create(:supply_item, owner:, name: "Frozen whole grain waffles", unit: "box")
    }
    oats = create(:recipe, created_by: owner, name: "Overnight oats", servings: 6)
    create(:recipe_ingredient, recipe: oats, supply_item: items[:oats], quantity: BigDecimal("1.5"))
    create(:recipe_ingredient, recipe: oats, supply_item: items[:milk], quantity: BigDecimal("0.5"))
    eggs = create(:recipe, created_by: owner, name: "Veggie scrambled eggs", servings: 6)
    create(:recipe_ingredient, recipe: eggs, supply_item: items[:eggs], quantity: BigDecimal(1))
    create(:recipe_ingredient, recipe: eggs, supply_item: items[:vegetables], quantity: BigDecimal("0.5"))
    create(:recipe_ingredient, recipe: eggs, supply_item: items[:cheddar], quantity: BigDecimal("0.25"))
    defaults = {oats: 3, milk: 1, eggs: 2, vegetables: 2, cheddar: 1, waffles: 4}
    stock = defaults.merge(on_hand).to_h do |key, amount|
      [key, create(:stock_level, home:, supply_item: items.fetch(key), on_hand: amount)]
    end
    create(:census_entry, home:, recorded_by: owner, resident_count: 5, effective_on: week_of - 30)
    weekly_menu = create(:weekly_menu, home:, week_of:)
    planned_meal = create(:planned_meal, weekly_menu:, day:, meal: "breakfast", main_recipe: oats, alternative_recipe: eggs)
    MapleBreakfast.new(owner:, home:, weekly_menu:, planned_meal:, items:, stock:)
  end
end

RSpec::Matchers.define_negated_matcher :not_change, :change

RSpec.configure do |config|
  config.include MealScenarios
  config.include ActiveSupport::Testing::TimeHelpers
end
