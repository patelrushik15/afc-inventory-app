class Homes::RecipesController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate, only: %i[index new create]
  before_action :set_home
  verify_authorized
  verify_authorized_scoped only: %i[index]

  def index
    authorize! @home, to: :read?, with: HomePolicy
    @pagy, @recipes = pagy(:offset, authorized_scope(@home.recipes, type: :active_record_relation, as: :read, with: RecipePolicy).order(:id).preload({created_by: {owned_homes: :memberships}}), limit: PAGE_LIMIT)
    new_recipe = @home.recipes.build
    new_recipe.created_by = current_account
    @can_create_recipes = allowed_to?(:manage?, new_recipe, with: RecipePolicy)
  end

  def new
    authorize! @home, to: :read?, with: HomePolicy
    @recipe = @home.recipes.build
    @recipe.created_by = current_account
    authorize! @recipe, to: :manage?, with: RecipePolicy
    load_reference_options
  end

  def create
    authorize! @home, to: :read?, with: HomePolicy
    @recipe = @home.recipes.build(recipe_params)
    @recipe.created_by = current_account
    authorize! @recipe, to: :manage?, with: RecipePolicy
    @recipe.based_on = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy).find(recipe_params[:based_on_id]) if recipe_params[:based_on_id].present?
    if @recipe.save
      redirect_to home_recipes_path(@home), status: :see_other,
        success: t(".success")
    else
      load_reference_options
      render :new, status: :unprocessable_content
    end
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def new_based_on_options
    authorize! @home, to: :read?, with: HomePolicy
    @recipe = @home.recipes.build
    @recipe.created_by = current_account
    authorize! @recipe, to: :manage?, with: RecipePolicy
    pattern = "%#{Recipe.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    recipes = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(Recipe.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: recipes.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  private

  def set_home
    @home = authorized_scope(Home.all, type: :active_record_relation, as: :read, with: HomePolicy).preload(:memberships).find(params.expect(:home_id))
  end

  def recipe_params
    params.expect(recipe: [:name, :meal_type, :servings, :based_on_id, :source_url, :instructions])
  end

  def load_reference_options
    @recipe_based_on_id_options = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(id: @recipe.based_on_id).pluck(:name, :id)
  end
end
