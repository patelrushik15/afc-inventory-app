class Homes::StockLevelsController < ApplicationController
  # The inventory page groups one page of stock levels by storage type; a home rarely stocks more than this.
  PAGE_LIMIT = 100
  ADD_OPTIONS_LIMIT = 200

  before_action :authenticate, only: %i[index new create]
  before_action :set_home
  verify_authorized
  verify_authorized_scoped only: %i[index]

  # Inventory: the home's stock levels grouped by storage type, with Log usage / Log received on each row, and Add
  # item / Remove for the House Manager and Owner.
  def index
    authorize! @home, to: :read?, with: HomePolicy
    relation = authorized_scope(@home.stock_levels, type: :active_record_relation, as: :read, with: StockLevelPolicy)
      .joins(:supply_item)
      .merge(SupplyItem.in_order_of(:storage_type, SupplyItem.storage_types.keys))
      .order(SupplyItem.arel_table[:name], :id)
      .preload({supply_item: {owner: {owned_homes: :memberships}}})
    @pagy, @stock_levels = pagy(:offset, relation, limit: PAGE_LIMIT)
    @stock_level_groups = @stock_levels.group_by { |stock_level| stock_level.supply_item.storage_type }
    new_stock_level = @home.stock_levels.build
    @can_create_stock_levels = allowed_to?(:stock?, new_stock_level, with: StockLevelPolicy)
    new_inventory_log = @home.inventory_logs.build
    new_inventory_log.logged_by = current_account
    @can_log = allowed_to?(:read?, new_inventory_log, with: InventoryLogPolicy)
    return unless @can_create_stock_levels

    @new_stock_level = StockLevel.new(home: @home, on_hand: 0)
    @add_item_options = addable_supply_items.pluck(:name, :id)
  end

  def new
    authorize! @home, to: :read?, with: HomePolicy
    @stock_level = @home.stock_levels.build
    authorize! @stock_level, to: :stock?, with: StockLevelPolicy
    load_reference_options
  end

  def create
    authorize! @home, to: :read?, with: HomePolicy
    @stock_level = @home.stock_levels.build(stock_level_params)
    authorize! @stock_level, to: :stock?, with: StockLevelPolicy
    @stock_level.supply_item = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy).find(stock_level_params[:supply_item_id]) if stock_level_params[:supply_item_id].present?
    if @stock_level.save
      redirect_to home_stock_levels_path(@home), status: :see_other,
        success: t(".success")
    else
      load_reference_options
      render :new, status: :unprocessable_content
    end
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def new_supply_item_options
    authorize! @home, to: :read?, with: HomePolicy
    @stock_level = @home.stock_levels.build
    authorize! @stock_level, to: :stock?, with: StockLevelPolicy
    pattern = "%#{SupplyItem.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    supply_items = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy)
      .where(SupplyItem.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: supply_items.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  private

  def set_home
    @home = authorized_scope(Home.all, type: :active_record_relation, as: :read, with: HomePolicy).preload(:memberships).find(params.expect(:home_id))
  end

  def stock_level_params
    params.expect(stock_level: [:supply_item_id, :on_hand])
  end

  # Items the inventory's Add form offers: the home owner's catalog, as this person may read it, not yet stocked here.
  def addable_supply_items
    authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy)
      .where(owner_id: @home.owner_id)
      .where.not(id: @home.stock_levels.select(:supply_item_id))
      .order(:name, :id).limit(ADD_OPTIONS_LIMIT)
  end

  def load_reference_options
    @stock_level_supply_item_id_options = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy)
      .where(id: @stock_level.supply_item_id).pluck(:name, :id)
  end
end
