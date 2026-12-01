class HomesController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate, only: %i[index show edit update destroy]
  before_action :set_home, only: %i[edit update destroy]
  verify_authorized
  skip_verify_authorized only: %i[index]
  verify_authorized_scoped only: %i[index show]

  def index
    relation = authorized_scope(Home.all, type: :active_record_relation, as: :read, with: HomePolicy).order(:id).preload(:memberships)
    @pagy, @homes = pagy(:offset, relation, limit: PAGE_LIMIT)
    @new_home = Home.new
    @new_home.owner = current_account
  end

  def show
    @home = authorized_scope(Home.all, type: :active_record_relation, as: :read, with: HomePolicy).preload(:memberships, :owner).find(params.expect(:id))
    authorize! @home, to: :read?, with: HomePolicy
    @weekly_menus_pagy, @weekly_menus = pagy(:countless, authorized_scope(@home.weekly_menus, type: :active_record_relation, as: :read, with: WeeklyMenuPolicy).newest_first, page: 1, limit: 5)
    @low_stock_levels_pagy, @low_stock_levels = pagy(:countless, authorized_scope(@home.low_stock_levels, type: :active_record_relation, as: :read, with: StockLevelPolicy).order(:id).preload({supply_item: {owner: {owned_homes: :memberships}}}), page: 1, limit: 5)
    @census_entries_pagy, @census_entries = pagy(:countless, authorized_scope(@home.census_entries, type: :active_record_relation, as: :read, with: CensusEntryPolicy).newest_first, page: 1, limit: 5)
    @stock_levels_pagy, @stock_levels = pagy(:countless, authorized_scope(@home.stock_levels, type: :active_record_relation, as: :read, with: StockLevelPolicy).order(:id).preload({supply_item: {owner: {owned_homes: :memberships}}}), page: 1, limit: 5)
    @inventory_logs_pagy, @inventory_logs = pagy(:countless, authorized_scope(@home.inventory_logs, type: :active_record_relation, as: :read, with: InventoryLogPolicy).newest_first.preload({supply_item: {owner: {owned_homes: :memberships}}}), page: 1, limit: 5)
    @shopping_lists_pagy, @shopping_lists = pagy(:countless, authorized_scope(@home.shopping_lists, type: :active_record_relation, as: :read, with: ShoppingListPolicy).newest_first, page: 1, limit: 5)
    @recipes_pagy, @recipes = pagy(:countless, authorized_scope(@home.recipes, type: :active_record_relation, as: :read, with: RecipePolicy).order(:id).preload({created_by: {owned_homes: :memberships}}), page: 1, limit: 5)
    # The staff list loads the signed-in person's User among others; preloading owned_homes keeps the
    # Add checks below (UserPolicy#own_homes?) from reading it once per record.
    @memberships_pagy, @memberships = pagy(:countless, authorized_scope(@home.memberships, type: :active_record_relation, as: :read, with: MembershipPolicy).order(:id).preload(user: :owned_homes), page: 1, limit: 5)
    new_weekly_menu = @home.weekly_menus.build
    @can_create_weekly_menus = allowed_to?(:manage?, new_weekly_menu, with: WeeklyMenuPolicy)
    new_census_entry = @home.census_entries.build
    new_census_entry.recorded_by = current_account
    @can_create_census_entries = allowed_to?(:manage?, new_census_entry, with: CensusEntryPolicy)
    new_stock_level = @home.stock_levels.build
    @can_create_stock_levels = allowed_to?(:stock?, new_stock_level, with: StockLevelPolicy)
    new_inventory_log = @home.inventory_logs.build
    new_inventory_log.logged_by = current_account
    @can_create_inventory_logs = allowed_to?(:read?, new_inventory_log, with: InventoryLogPolicy)
    new_shopping_list = @home.shopping_lists.build
    @can_create_shopping_lists = allowed_to?(:decide?, new_shopping_list, with: ShoppingListPolicy)
    new_recipe = @home.recipes.build
    new_recipe.created_by = current_account
    @can_create_recipes = allowed_to?(:manage?, new_recipe, with: RecipePolicy)
    new_membership = @home.memberships.build
    @can_create_memberships = allowed_to?(:manage?, new_membership, with: MembershipPolicy)
    load_dashboard
  end

  def new
    @home = Home.new
    @home.owner = current_account
    authorize! @home, to: :administer?, with: HomePolicy
  end

  def create
    @home = Home.new(home_params)
    @home.owner = current_account
    authorize! @home, to: :administer?, with: HomePolicy
    if @home.save
      redirect_to home_path(@home), status: :see_other,
        success: t(".success")
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    authorize! @home, to: :administer?, with: HomePolicy
  end

  def update
    authorize! @home, to: :administer?, with: HomePolicy
    if @home.update(home_params)
      redirect_to home_path(@home), status: :see_other,
        success: t(".success")
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    authorize! @home, to: :administer?, with: HomePolicy
    @home.destroy!
    redirect_to homes_path, status: :see_other,
      success: t(".success", descriptor: @home.name.truncate(60))
  rescue ActiveRecord::RecordNotDestroyed => error
    redirect_to homes_path, alert: error.record.errors.full_messages.to_sentence, status: :see_other
  end

  private

  # Dashboard: today's meals from the current weekly menu, the latest census, and what waits for approval.
  def load_dashboard
    @today = Date.current
    @current_weekly_menu = authorized_scope(@home.weekly_menus, type: :active_record_relation, as: :read, with: WeeklyMenuPolicy)
      .where(week_of: (@today - 6)..@today).newest_first.first
    @todays_meals = if @current_weekly_menu
      authorized_scope(@current_weekly_menu.planned_meals, type: :active_record_relation, as: :read, with: PlannedMealPolicy)
        .where(day: @today.strftime("%A").downcase).in_order_of(:meal, PlannedMeal.meals.keys)
        .preload(:weekly_menu, :main_recipe, :alternative_recipe, :change_requests, meal_service: :served_by)
    else
      PlannedMeal.none
    end
    @current_census = authorized_scope(@home.census_entries, type: :active_record_relation, as: :read, with: CensusEntryPolicy)
      .where(effective_on: ..@today).newest_first.preload(:recorded_by).first
    @can_approve = allowed_to?(:approve?, @home, with: HomePolicy)
    return unless @can_approve

    @waiting_change_requests = authorized_scope(MenuChangeRequest.awaiting_decision, type: :active_record_relation, as: :decide, with: MenuChangeRequestPolicy)
      .where(planned_meal_id: PlannedMeal.where(weekly_menu_id: @home.weekly_menus.select(:id)))
      .order(:created_at, :id).preload(:requested_by, :proposed_main_recipe, :proposed_alternative_recipe, :planned_meal).limit(10)
    @waiting_shopping_lists = authorized_scope(@home.shopping_lists.where(status: "draft"), type: :active_record_relation, as: :decide, with: ShoppingListPolicy)
      .newest_first.preload(:lines).limit(10)
  end

  def set_home
    @home = authorized_scope(Home.all, type: :active_record_relation, as: :administer, with: HomePolicy).find(params.expect(:id))
  end

  def home_params
    params.expect(home: [:name])
  end
end
