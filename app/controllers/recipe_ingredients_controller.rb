class RecipeIngredientsController < ApplicationController
  before_action :authenticate, only: %i[show edit update destroy]
  before_action :set_recipe_ingredient, only: %i[edit update destroy edit_supply_item_options]
  verify_authorized

  def show
    @recipe_ingredient = authorized_scope(RecipeIngredient.all, type: :active_record_relation, as: :read, with: RecipeIngredientPolicy).preload({recipe: [{created_by: {owned_homes: :memberships}}, {home: :memberships}]}, {supply_item: {owner: {owned_homes: :memberships}}}).find(params.expect(:id))
    authorize! @recipe_ingredient, to: :read?, with: RecipeIngredientPolicy
  end

  def edit
    authorize! @recipe_ingredient, to: :manage?, with: RecipeIngredientPolicy
    load_reference_options
  end

  def update
    authorize! @recipe_ingredient, to: :manage?, with: RecipeIngredientPolicy
    @recipe_ingredient.supply_item = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy).find(recipe_ingredient_params[:supply_item_id]) if recipe_ingredient_params[:supply_item_id].present?
    if @recipe_ingredient.update(recipe_ingredient_params)
      redirect_to recipe_path(@recipe_ingredient.recipe_id), status: :see_other,
        success: t(".success")
    else
      load_reference_options
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    authorize! @recipe_ingredient, to: :destroy?, with: RecipeIngredientPolicy
    destination = allowed_to?(:read?, @recipe_ingredient.recipe, with: RecipePolicy) ? recipe_path(@recipe_ingredient.recipe) : root_path
    @recipe_ingredient.destroy!
    redirect_to destination, status: :see_other,
      success: t(".success")
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def edit_supply_item_options
    authorize! @recipe_ingredient, to: :manage?, with: RecipeIngredientPolicy
    pattern = "%#{SupplyItem.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    supply_items = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy)
      .where(SupplyItem.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: supply_items.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  private

  def set_recipe_ingredient
    @recipe_ingredient = authorized_scope(RecipeIngredient.all, type: :active_record_relation, as: :manage, with: RecipeIngredientPolicy).preload({recipe: {home: :memberships}}).find(params.expect(:id))
  end

  def recipe_ingredient_params
    params.expect(recipe_ingredient: [:supply_item_id, :quantity, :unit])
  end

  def load_reference_options
    @recipe_ingredient_supply_item_id_options = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy)
      .where(id: @recipe_ingredient.supply_item_id).pluck(:name, :id)
  end
end
