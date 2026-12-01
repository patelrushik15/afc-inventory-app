class PlannedMealsController < ApplicationController
  before_action :authenticate, only: %i[show edit update destroy]
  before_action :set_planned_meal, only: %i[edit update destroy edit_main_recipe_options edit_alternative_recipe_options]
  verify_authorized
  verify_authorized_scoped only: %i[show]

  def show
    @planned_meal = authorized_scope(PlannedMeal.all, type: :active_record_relation, as: :read, with: PlannedMealPolicy).preload({alternative_recipe: [{created_by: {owned_homes: :memberships}}, {home: :memberships}]}, {main_recipe: [{created_by: {owned_homes: :memberships}}, {home: :memberships}]}, {meal_service: {planned_meal: {weekly_menu: {home: :memberships}}}}, {weekly_menu: {home: :memberships}}).find(params.expect(:id))
    authorize! @planned_meal, to: :read?, with: PlannedMealPolicy
    @change_requests_pagy, @change_requests = pagy(:countless, authorized_scope(@planned_meal.change_requests, type: :active_record_relation, as: :read, with: MenuChangeRequestPolicy).order(:id).preload(:requested_by), page: 1, limit: 5)
    new_menu_change_request = @planned_meal.change_requests.build
    new_menu_change_request.requested_by = current_account
    @can_create_change_requests = allowed_to?(:read?, new_menu_change_request, with: MenuChangeRequestPolicy)
  end

  def edit
    authorize! @planned_meal, to: :manage?, with: PlannedMealPolicy
    load_reference_options
  end

  def update
    authorize! @planned_meal, to: :manage?, with: PlannedMealPolicy
    @planned_meal.main_recipe = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy).find(planned_meal_params[:main_recipe_id]) if planned_meal_params[:main_recipe_id].present?
    @planned_meal.alternative_recipe = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy).find(planned_meal_params[:alternative_recipe_id]) if planned_meal_params[:alternative_recipe_id].present?
    if @planned_meal.update(planned_meal_params)
      redirect_to weekly_menu_path(@planned_meal.weekly_menu_id), status: :see_other,
        success: t(".success")
    else
      load_reference_options
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    authorize! @planned_meal, to: :destroy?, with: PlannedMealPolicy
    destination = allowed_to?(:read?, @planned_meal.weekly_menu, with: WeeklyMenuPolicy) ? weekly_menu_path(@planned_meal.weekly_menu) : root_path
    @planned_meal.destroy!
    redirect_to destination, status: :see_other,
      success: t(".success")
  rescue ActiveRecord::RecordNotDestroyed => error
    redirect_to destination, alert: error.record.errors.full_messages.to_sentence, status: :see_other
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def edit_main_recipe_options
    authorize! @planned_meal, to: :manage?, with: PlannedMealPolicy
    pattern = "%#{Recipe.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    recipes = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(Recipe.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: recipes.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def edit_alternative_recipe_options
    authorize! @planned_meal, to: :manage?, with: PlannedMealPolicy
    pattern = "%#{Recipe.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    recipes = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(Recipe.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: recipes.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  private

  def set_planned_meal
    @planned_meal = authorized_scope(PlannedMeal.all, type: :active_record_relation, as: :manage, with: PlannedMealPolicy).preload({weekly_menu: {home: :memberships}}).find(params.expect(:id))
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
