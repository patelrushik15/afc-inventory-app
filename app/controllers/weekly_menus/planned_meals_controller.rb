class WeeklyMenus::PlannedMealsController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate, only: %i[index new create]
  before_action :set_weekly_menu
  verify_authorized
  verify_authorized_scoped only: %i[index]

  def index
    authorize! @weekly_menu, to: :read?, with: WeeklyMenuPolicy
    @pagy, @planned_meals = pagy(:offset, authorized_scope(@weekly_menu.planned_meals, type: :active_record_relation, as: :read, with: PlannedMealPolicy).order(:id).preload({alternative_recipe: [{created_by: {owned_homes: :memberships}}, {home: :memberships}]}, {main_recipe: [{created_by: {owned_homes: :memberships}}, {home: :memberships}]}), limit: PAGE_LIMIT)
    new_planned_meal = @weekly_menu.planned_meals.build
    @can_create_planned_meals = allowed_to?(:manage?, new_planned_meal, with: PlannedMealPolicy)
  end

  def new
    authorize! @weekly_menu, to: :read?, with: WeeklyMenuPolicy
    @planned_meal = @weekly_menu.planned_meals.build
    authorize! @planned_meal, to: :manage?, with: PlannedMealPolicy
    load_reference_options
  end

  def create
    authorize! @weekly_menu, to: :read?, with: WeeklyMenuPolicy
    @planned_meal = @weekly_menu.planned_meals.build(planned_meal_params)
    authorize! @planned_meal, to: :manage?, with: PlannedMealPolicy
    @planned_meal.main_recipe = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy).find(planned_meal_params[:main_recipe_id]) if planned_meal_params[:main_recipe_id].present?
    @planned_meal.alternative_recipe = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy).find(planned_meal_params[:alternative_recipe_id]) if planned_meal_params[:alternative_recipe_id].present?
    if @planned_meal.save
      redirect_to weekly_menu_path(@weekly_menu), status: :see_other,
        success: t(".success")
    else
      load_reference_options
      render :new, status: :unprocessable_content
    end
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def new_main_recipe_options
    authorize! @weekly_menu, to: :read?, with: WeeklyMenuPolicy
    @planned_meal = @weekly_menu.planned_meals.build
    authorize! @planned_meal, to: :manage?, with: PlannedMealPolicy
    pattern = "%#{Recipe.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    recipes = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(Recipe.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: recipes.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def new_alternative_recipe_options
    authorize! @weekly_menu, to: :read?, with: WeeklyMenuPolicy
    @planned_meal = @weekly_menu.planned_meals.build
    authorize! @planned_meal, to: :manage?, with: PlannedMealPolicy
    pattern = "%#{Recipe.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    recipes = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(Recipe.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: recipes.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  private

  def set_weekly_menu
    @weekly_menu = authorized_scope(WeeklyMenu.all, type: :active_record_relation, as: :read, with: WeeklyMenuPolicy).preload({home: :memberships}).find(params.expect(:weekly_menu_id))
  end

  def planned_meal_params
    params.expect(planned_meal: [:day, :meal, :main_recipe_id, :alternative_recipe_id])
  end

  def load_reference_options
    @planned_meal_main_recipe_id_options = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(id: @planned_meal.main_recipe_id).pluck(:name, :id)
    @planned_meal_alternative_recipe_id_options = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(id: @planned_meal.alternative_recipe_id).pluck(:name, :id)
  end
end
