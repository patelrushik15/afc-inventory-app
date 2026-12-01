class PlannedMeals::ChangeRequestsController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate, only: %i[index new create]
  before_action :set_planned_meal
  verify_authorized
  verify_authorized_scoped only: %i[index]

  def index
    authorize! @planned_meal, to: :read?, with: PlannedMealPolicy
    @pagy, @change_requests = pagy(:offset, authorized_scope(@planned_meal.change_requests, type: :active_record_relation, as: :read, with: MenuChangeRequestPolicy).order(:id).preload(:requested_by), limit: PAGE_LIMIT)
    new_menu_change_request = @planned_meal.change_requests.build
    new_menu_change_request.requested_by = current_account
    @can_create_change_requests = allowed_to?(:read?, new_menu_change_request, with: MenuChangeRequestPolicy)
  end

  def new
    authorize! @planned_meal, to: :read?, with: PlannedMealPolicy
    @menu_change_request = @planned_meal.change_requests.build
    @menu_change_request.requested_by = current_account
    authorize! @menu_change_request, to: :read?, with: MenuChangeRequestPolicy
    load_reference_options
  end

  def create
    authorize! @planned_meal, to: :read?, with: PlannedMealPolicy
    @menu_change_request = @planned_meal.change_requests.build(menu_change_request_params)
    @menu_change_request.requested_by = current_account
    authorize! @menu_change_request, to: :read?, with: MenuChangeRequestPolicy
    @menu_change_request.proposed_main_recipe = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy).find(menu_change_request_params[:proposed_main_recipe_id]) if menu_change_request_params[:proposed_main_recipe_id].present?
    @menu_change_request.proposed_alternative_recipe = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy).find(menu_change_request_params[:proposed_alternative_recipe_id]) if menu_change_request_params[:proposed_alternative_recipe_id].present?
    if @menu_change_request.save
      redirect_to planned_meal_path(@planned_meal), status: :see_other,
        success: t(".success")
    else
      load_reference_options
      render :new, status: :unprocessable_content
    end
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def new_proposed_main_recipe_options
    authorize! @planned_meal, to: :read?, with: PlannedMealPolicy
    @menu_change_request = @planned_meal.change_requests.build
    @menu_change_request.requested_by = current_account
    authorize! @menu_change_request, to: :read?, with: MenuChangeRequestPolicy
    pattern = "%#{Recipe.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    recipes = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(Recipe.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: recipes.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def new_proposed_alternative_recipe_options
    authorize! @planned_meal, to: :read?, with: PlannedMealPolicy
    @menu_change_request = @planned_meal.change_requests.build
    @menu_change_request.requested_by = current_account
    authorize! @menu_change_request, to: :read?, with: MenuChangeRequestPolicy
    pattern = "%#{Recipe.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    recipes = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(Recipe.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: recipes.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  private

  def set_planned_meal
    @planned_meal = authorized_scope(PlannedMeal.all, type: :active_record_relation, as: :read, with: PlannedMealPolicy).preload(:main_recipe, :alternative_recipe, {weekly_menu: {home: :memberships}}).find(params.expect(:planned_meal_id))
  end

  def menu_change_request_params
    params.expect(menu_change_request: [:proposed_main_recipe_id, :proposed_alternative_recipe_id, :reason])
  end

  def load_reference_options
    @menu_change_request_proposed_main_recipe_id_options = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(id: @menu_change_request.proposed_main_recipe_id).pluck(:name, :id)
    @menu_change_request_proposed_alternative_recipe_id_options = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(id: @menu_change_request.proposed_alternative_recipe_id).pluck(:name, :id)
  end
end
