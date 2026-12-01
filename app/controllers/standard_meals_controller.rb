class StandardMealsController < ApplicationController
  before_action :authenticate, only: %i[show edit update destroy]
  before_action :set_standard_meal, only: %i[edit update destroy edit_main_recipe_options edit_alternative_recipe_options]
  verify_authorized

  def show
    @standard_meal = authorized_scope(StandardMeal.all, type: :active_record_relation, as: :read, with: StandardMealPolicy).preload({alternative_recipe: [{created_by: {owned_homes: :memberships}}, {home: :memberships}]}, {main_recipe: [{created_by: {owned_homes: :memberships}}, {home: :memberships}]}, {standard_week: {owner: {owned_homes: :memberships}}}).find(params.expect(:id))
    authorize! @standard_meal, to: :read?, with: StandardMealPolicy
  end

  def edit
    authorize! @standard_meal, to: :manage?, with: StandardMealPolicy
    load_reference_options
  end

  def update
    authorize! @standard_meal, to: :manage?, with: StandardMealPolicy
    @standard_meal.main_recipe = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy).find(standard_meal_params[:main_recipe_id]) if standard_meal_params[:main_recipe_id].present?
    @standard_meal.alternative_recipe = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy).find(standard_meal_params[:alternative_recipe_id]) if standard_meal_params[:alternative_recipe_id].present?
    if @standard_meal.update(standard_meal_params)
      redirect_to standard_week_path(@standard_meal.standard_week_id), status: :see_other,
        success: t(".success")
    else
      load_reference_options
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    authorize! @standard_meal, to: :destroy?, with: StandardMealPolicy
    destination = allowed_to?(:read?, @standard_meal.standard_week, with: StandardWeekPolicy) ? standard_week_path(@standard_meal.standard_week) : root_path
    @standard_meal.destroy!
    redirect_to destination, status: :see_other,
      success: t(".success")
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def edit_main_recipe_options
    authorize! @standard_meal, to: :manage?, with: StandardMealPolicy
    pattern = "%#{Recipe.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    recipes = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(Recipe.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: recipes.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def edit_alternative_recipe_options
    authorize! @standard_meal, to: :manage?, with: StandardMealPolicy
    pattern = "%#{Recipe.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    recipes = authorized_scope(Recipe.all, type: :active_record_relation, as: :read, with: RecipePolicy)
      .where(Recipe.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: recipes.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  private

  def set_standard_meal
    @standard_meal = authorized_scope(StandardMeal.all, type: :active_record_relation, as: :manage, with: StandardMealPolicy).preload(:standard_week).find(params.expect(:id))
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
