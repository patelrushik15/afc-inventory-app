class RecipesController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate, only: %i[index show edit update destroy]
  before_action :set_recipe, only: %i[edit update destroy edit_based_on_options]
  verify_authorized
  skip_verify_authorized only: %i[index]
  verify_authorized_scoped only: %i[index show]

  def index
    relation = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy).order(:id).preload({created_by: {owned_homes: :memberships}}, {home: :memberships})
    @pagy, @recipes = pagy(:offset, relation, limit: PAGE_LIMIT)
    @new_recipe = Recipe.new
    @new_recipe.created_by = current_account
    ActiveRecord::Associations::Preloader.new(
      records: [@new_recipe],
      associations: [{home: :memberships}]
    ).call
  end

  def show
    @recipe = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy).preload({based_on: [{created_by: {owned_homes: :memberships}}, {home: :memberships}]}, {created_by: {owned_homes: :memberships}}, {home: :memberships}).find(params.expect(:id))
    authorize! @recipe, to: :read?, with: RecipePolicy
    @ingredients_pagy, @ingredients = pagy(:countless, authorized_scope(@recipe.ingredients, type: :active_record_relation, as: :read, with: RecipeIngredientPolicy).order(:id).preload({supply_item: {owner: {owned_homes: :memberships}}}), page: 1, limit: 5)
    new_recipe_ingredient = @recipe.ingredients.build
    @can_create_ingredients = allowed_to?(:manage?, new_recipe_ingredient, with: RecipeIngredientPolicy)
  end

  def new
    @recipe = Recipe.new
    @recipe.created_by = current_account
    ActiveRecord::Associations::Preloader.new(
      records: [@recipe],
      associations: [{home: :memberships}]
    ).call
    authorize! @recipe, to: :manage?, with: RecipePolicy
    load_reference_options
  end

  def create
    @recipe = Recipe.new(recipe_params)
    @recipe.created_by = current_account
    ActiveRecord::Associations::Preloader.new(
      records: [@recipe],
      associations: [{home: :memberships}]
    ).call
    authorize! @recipe, to: :manage?, with: RecipePolicy
    @recipe.based_on = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy).find(recipe_params[:based_on_id]) if recipe_params[:based_on_id].present?
    if @recipe.save
      redirect_to recipe_path(@recipe), status: :see_other,
        success: t(".success")
    else
      load_reference_options
      render :new, status: :unprocessable_content
    end
  end

  def edit
    authorize! @recipe, to: :manage?, with: RecipePolicy
    load_reference_options
  end

  def update
    authorize! @recipe, to: :manage?, with: RecipePolicy
    @recipe.based_on = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy).find(recipe_params[:based_on_id]) if recipe_params[:based_on_id].present?
    if @recipe.update(recipe_params)
      redirect_to recipe_path(@recipe), status: :see_other,
        success: t(".success")
    else
      load_reference_options
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    authorize! @recipe, to: :destroy?, with: RecipePolicy
    @recipe.destroy!
    redirect_to recipes_path, status: :see_other,
      success: t(".success", descriptor: @recipe.name.truncate(60))
  rescue ActiveRecord::RecordNotDestroyed => error
    redirect_to recipes_path, alert: error.record.errors.full_messages.to_sentence, status: :see_other
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def new_based_on_options
    @recipe = Recipe.new
    @recipe.created_by = current_account
    ActiveRecord::Associations::Preloader.new(
      records: [@recipe],
      associations: [{home: :memberships}]
    ).call
    authorize! @recipe, to: :manage?, with: RecipePolicy
    pattern = "%#{Recipe.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    recipes = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(Recipe.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: recipes.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def edit_based_on_options
    authorize! @recipe, to: :manage?, with: RecipePolicy
    pattern = "%#{Recipe.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    recipes = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(Recipe.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: recipes.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  private

  def set_recipe
    @recipe = authorized_scope(Recipe.all, type: :active_record_relation, as: :manage, with: RecipePolicy).preload({home: :memberships}).find(params.expect(:id))
  end

  def recipe_params
    params.expect(recipe: [:name, :meal_type, :servings, :based_on_id, :source_url, :instructions])
  end

  def load_reference_options
    @recipe_based_on_id_options = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(id: @recipe.based_on_id).pluck(:name, :id)
  end
end
