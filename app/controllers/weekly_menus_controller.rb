class WeeklyMenusController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate, only: %i[index show edit update destroy]
  before_action :set_weekly_menu, only: %i[edit update destroy edit_standard_week_options]
  verify_authorized
  skip_verify_authorized only: %i[index]
  verify_authorized_scoped only: %i[index show]

  def index
    relation = authorized_scope(WeeklyMenu.all, type: :active_record_relation, as: :read, with: WeeklyMenuPolicy).newest_first.preload({home: :memberships})
    @pagy, @weekly_menus = pagy(:offset, relation, limit: PAGE_LIMIT)
  end

  def show
    @weekly_menu = authorized_scope(WeeklyMenu.all, type: :active_record_relation, as: :read, with: WeeklyMenuPolicy).preload({home: :memberships}, {standard_week: {owner: {owned_homes: :memberships}}}).find(params.expect(:id))
    authorize! @weekly_menu, to: :read?, with: WeeklyMenuPolicy
    @planned_meals_pagy, @planned_meals = pagy(:countless, authorized_scope(@weekly_menu.planned_meals, type: :active_record_relation, as: :read, with: PlannedMealPolicy).order(:id).preload({alternative_recipe: [{created_by: {owned_homes: :memberships}}, {home: :memberships}]}, {main_recipe: [{created_by: {owned_homes: :memberships}}, {home: :memberships}]}), page: 1, limit: 5)
    new_planned_meal = @weekly_menu.planned_meals.build
    @can_create_planned_meals = allowed_to?(:manage?, new_planned_meal, with: PlannedMealPolicy)
  end

  def edit
    authorize! @weekly_menu, to: :manage?, with: WeeklyMenuPolicy
    load_reference_options
  end

  def update
    authorize! @weekly_menu, to: :manage?, with: WeeklyMenuPolicy
    @weekly_menu.standard_week = authorized_scope(StandardWeek.all, type: :active_record_relation, as: :read, with: StandardWeekPolicy).find(weekly_menu_params[:standard_week_id]) if weekly_menu_params[:standard_week_id].present?
    if @weekly_menu.update(weekly_menu_params)
      redirect_to weekly_menu_path(@weekly_menu), status: :see_other,
        success: t(".success")
    else
      load_reference_options
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    authorize! @weekly_menu, to: :destroy?, with: WeeklyMenuPolicy
    @weekly_menu.destroy!
    redirect_to weekly_menus_path, status: :see_other,
      success: t(".success")
  rescue ActiveRecord::RecordNotDestroyed => error
    redirect_to weekly_menus_path, alert: error.record.errors.full_messages.to_sentence, status: :see_other
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def edit_standard_week_options
    authorize! @weekly_menu, to: :manage?, with: WeeklyMenuPolicy
    pattern = "%#{StandardWeek.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    standard_weeks = authorized_scope(StandardWeek.all, type: :active_record_relation, as: :read, with: StandardWeekPolicy)
      .where(StandardWeek.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: standard_weeks.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  private

  def set_weekly_menu
    @weekly_menu = authorized_scope(WeeklyMenu.all, type: :active_record_relation, as: :manage, with: WeeklyMenuPolicy).preload({home: :memberships}).find(params.expect(:id))
  end

  def weekly_menu_params
    params.expect(weekly_menu: [:week_of, :standard_week_id])
  end

  def load_reference_options
    @weekly_menu_standard_week_id_options = authorized_scope(StandardWeek.all, type: :active_record_relation, as: :read, with: StandardWeekPolicy)
      .where(id: @weekly_menu.standard_week_id).pluck(:name, :id)
  end
end
