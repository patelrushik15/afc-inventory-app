class StandardWeeksController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate, only: %i[index show edit update destroy]
  before_action :set_standard_week, only: %i[edit update destroy]
  verify_authorized
  skip_verify_authorized only: %i[index]
  verify_authorized_scoped only: %i[index show]

  def index
    relation = authorized_scope(StandardWeek.all, type: :active_record_relation, as: :read, with: StandardWeekPolicy).by_week_number.preload({owner: {owned_homes: :memberships}})
    @pagy, @standard_weeks = pagy(:offset, relation, limit: PAGE_LIMIT)
    @new_standard_week = StandardWeek.new
    @new_standard_week.owner = current_account
  end

  def show
    @standard_week = authorized_scope(StandardWeek.all, type: :active_record_relation, as: :read, with: StandardWeekPolicy).preload({owner: {owned_homes: :memberships}}).find(params.expect(:id))
    authorize! @standard_week, to: :read?, with: StandardWeekPolicy
    @standard_meals_pagy, @standard_meals = pagy(:countless, authorized_scope(@standard_week.standard_meals, type: :active_record_relation, as: :read, with: StandardMealPolicy).order(:id).preload({alternative_recipe: [{created_by: {owned_homes: :memberships}}, {home: :memberships}]}, {main_recipe: [{created_by: {owned_homes: :memberships}}, {home: :memberships}]}), page: 1, limit: 5)
    new_standard_meal = @standard_week.standard_meals.build
    @can_create_standard_meals = allowed_to?(:manage?, new_standard_meal, with: StandardMealPolicy)
  end

  def new
    @standard_week = StandardWeek.new
    @standard_week.owner = current_account
    authorize! @standard_week, to: :manage?, with: StandardWeekPolicy
  end

  def create
    @standard_week = StandardWeek.new(standard_week_params)
    @standard_week.owner = current_account
    authorize! @standard_week, to: :manage?, with: StandardWeekPolicy
    if @standard_week.save
      redirect_to standard_week_path(@standard_week), status: :see_other,
        success: t(".success")
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    authorize! @standard_week, to: :manage?, with: StandardWeekPolicy
  end

  def update
    authorize! @standard_week, to: :manage?, with: StandardWeekPolicy
    if @standard_week.update(standard_week_params)
      redirect_to standard_week_path(@standard_week), status: :see_other,
        success: t(".success")
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    authorize! @standard_week, to: :destroy?, with: StandardWeekPolicy
    @standard_week.destroy!
    redirect_to standard_weeks_path, status: :see_other,
      success: t(".success", descriptor: @standard_week.name.truncate(60))
  end

  private

  def set_standard_week
    @standard_week = authorized_scope(StandardWeek.all, type: :active_record_relation, as: :manage, with: StandardWeekPolicy).find(params.expect(:id))
  end

  def standard_week_params
    params.expect(standard_week: [:name, :week_number])
  end
end
