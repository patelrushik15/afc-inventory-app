class Homes::WeeklyMenusController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate, only: %i[index new create]
  before_action :set_home
  verify_authorized
  verify_authorized_scoped only: %i[index]

  def index
    authorize! @home, to: :read?, with: HomePolicy
    @pagy, @weekly_menus = pagy(:offset, authorized_scope(@home.weekly_menus, type: :active_record_relation, as: :read, with: WeeklyMenuPolicy).newest_first, limit: PAGE_LIMIT)
    new_weekly_menu = @home.weekly_menus.build
    @can_create_weekly_menus = allowed_to?(:manage?, new_weekly_menu, with: WeeklyMenuPolicy)
  end

  def new
    authorize! @home, to: :read?, with: HomePolicy
    @weekly_menu = @home.weekly_menus.build
    authorize! @weekly_menu, to: :manage?, with: WeeklyMenuPolicy
    load_reference_options
  end

  def create
    authorize! @home, to: :read?, with: HomePolicy
    @weekly_menu = @home.weekly_menus.build(weekly_menu_params)
    authorize! @weekly_menu, to: :manage?, with: WeeklyMenuPolicy
    @weekly_menu.standard_week = authorized_scope(StandardWeek.all, type: :active_record_relation, as: :read, with: StandardWeekPolicy).find(weekly_menu_params[:standard_week_id]) if weekly_menu_params[:standard_week_id].present?
    if @weekly_menu.save_with_standard_meals
      redirect_to home_weekly_menus_path(@home), status: :see_other,
        success: t(".success")
    else
      load_reference_options
      render :new, status: :unprocessable_content
    end
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def new_standard_week_options
    authorize! @home, to: :read?, with: HomePolicy
    @weekly_menu = @home.weekly_menus.build
    authorize! @weekly_menu, to: :manage?, with: WeeklyMenuPolicy
    pattern = "%#{StandardWeek.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    standard_weeks = authorized_scope(StandardWeek.all, type: :active_record_relation, as: :read, with: StandardWeekPolicy)
      .where(StandardWeek.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: standard_weeks.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  private

  def set_home
    @home = authorized_scope(Home.all, type: :active_record_relation, as: :read, with: HomePolicy).preload(:memberships).find(params.expect(:home_id))
  end

  def weekly_menu_params
    params.expect(weekly_menu: [:week_of, :standard_week_id])
  end

  def load_reference_options
    @weekly_menu_standard_week_id_options = authorized_scope(StandardWeek.all, type: :active_record_relation, as: :read, with: StandardWeekPolicy)
      .where(id: @weekly_menu.standard_week_id).pluck(:name, :id)
  end
end
