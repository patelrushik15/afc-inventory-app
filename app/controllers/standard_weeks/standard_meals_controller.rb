class StandardWeeks::StandardMealsController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate, only: %i[index new create]
  before_action :set_standard_week
  verify_authorized
  verify_authorized_scoped only: %i[index]

  def index
    authorize! @standard_week, to: :read?, with: StandardWeekPolicy
    @pagy, @standard_meals = pagy(:offset, authorized_scope(@standard_week.standard_meals, type: :active_record_relation, as: :read, with: StandardMealPolicy).order(:id).preload({alternative_recipe: [{created_by: {owned_homes: :memberships}}, {home: :memberships}]}, {main_recipe: [{created_by: {owned_homes: :memberships}}, {home: :memberships}]}), limit: PAGE_LIMIT)
    new_standard_meal = @standard_week.standard_meals.build
    @can_create_standard_meals = allowed_to?(:manage?, new_standard_meal, with: StandardMealPolicy)
  end

  def new
    authorize! @standard_week, to: :read?, with: StandardWeekPolicy
    @standard_meal = @standard_week.standard_meals.build
    authorize! @standard_meal, to: :manage?, with: StandardMealPolicy
    load_reference_options
  end

  def create
    authorize! @standard_week, to: :read?, with: StandardWeekPolicy
    @standard_meal = @standard_week.standard_meals.build(standard_meal_params)
    authorize! @standard_meal, to: :manage?, with: StandardMealPolicy
    @standard_meal.main_recipe = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy).find(standard_meal_params[:main_recipe_id]) if standard_meal_params[:main_recipe_id].present?
    @standard_meal.alternative_recipe = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy).find(standard_meal_params[:alternative_recipe_id]) if standard_meal_params[:alternative_recipe_id].present?
    if @standard_meal.save
      redirect_to standard_week_path(@standard_week), status: :see_other,
        success: t(".success")
    else
      load_reference_options
      render :new, status: :unprocessable_content
    end
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def new_main_recipe_options
    authorize! @standard_week, to: :read?, with: StandardWeekPolicy
    @standard_meal = @standard_week.standard_meals.build
    authorize! @standard_meal, to: :manage?, with: StandardMealPolicy
    pattern = "%#{Recipe.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    recipes = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(Recipe.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: recipes.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def new_alternative_recipe_options
    authorize! @standard_week, to: :read?, with: StandardWeekPolicy
    @standard_meal = @standard_week.standard_meals.build
    authorize! @standard_meal, to: :manage?, with: StandardMealPolicy
    pattern = "%#{Recipe.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    recipes = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(Recipe.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: recipes.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  private

  def set_standard_week
    @standard_week = authorized_scope(StandardWeek.all, type: :active_record_relation, as: :read, with: StandardWeekPolicy).preload({owner: {owned_homes: :memberships}}).find(params.expect(:standard_week_id))
  end

  def standard_meal_params
    params.expect(standard_meal: [:day, :meal, :main_recipe_id, :alternative_recipe_id])
  end

  def load_reference_options
    @standard_meal_main_recipe_id_options = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(id: @standard_meal.main_recipe_id).pluck(:name, :id)
    @standard_meal_alternative_recipe_id_options = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(id: @standard_meal.alternative_recipe_id).pluck(:name, :id)
  end
end
