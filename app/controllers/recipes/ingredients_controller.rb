class Recipes::IngredientsController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate, only: %i[index new create]
  before_action :set_recipe
  verify_authorized
  verify_authorized_scoped only: %i[index]

  def index
    authorize! @recipe, to: :read?, with: RecipePolicy
    @pagy, @ingredients = pagy(:offset, authorized_scope(@recipe.ingredients, type: :active_record_relation, as: :read, with: RecipeIngredientPolicy).order(:id).preload({supply_item: {owner: {owned_homes: :memberships}}}), limit: PAGE_LIMIT)
    new_recipe_ingredient = @recipe.ingredients.build
    @can_create_ingredients = allowed_to?(:manage?, new_recipe_ingredient, with: RecipeIngredientPolicy)
  end

  def new
    authorize! @recipe, to: :read?, with: RecipePolicy
    @recipe_ingredient = @recipe.ingredients.build
    authorize! @recipe_ingredient, to: :manage?, with: RecipeIngredientPolicy
    load_reference_options
  end

  def create
    authorize! @recipe, to: :read?, with: RecipePolicy
    @recipe_ingredient = @recipe.ingredients.build(recipe_ingredient_params)
    authorize! @recipe_ingredient, to: :manage?, with: RecipeIngredientPolicy
    @recipe_ingredient.supply_item = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy).find(recipe_ingredient_params[:supply_item_id]) if recipe_ingredient_params[:supply_item_id].present?
    if @recipe_ingredient.save
      redirect_to recipe_path(@recipe), status: :see_other,
        success: t(".success")
    else
      load_reference_options
      render :new, status: :unprocessable_content
    end
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def new_supply_item_options
    authorize! @recipe, to: :read?, with: RecipePolicy
    @recipe_ingredient = @recipe.ingredients.build
    authorize! @recipe_ingredient, to: :manage?, with: RecipeIngredientPolicy
    pattern = "%#{SupplyItem.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    supply_items = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy)
      .where(SupplyItem.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: supply_items.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  private

  def set_recipe
    @recipe = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy).preload({created_by: {owned_homes: :memberships}}, {home: :memberships}).find(params.expect(:recipe_id))
  end

  def recipe_ingredient_params
    params.expect(recipe_ingredient: [:supply_item_id, :quantity, :unit])
  end

  def load_reference_options
    @recipe_ingredient_supply_item_id_options = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy)
      .where(id: @recipe_ingredient.supply_item_id).pluck(:name, :id)
  end
end
