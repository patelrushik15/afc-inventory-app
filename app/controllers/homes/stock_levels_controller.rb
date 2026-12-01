class Homes::StockLevelsController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate, only: %i[index new create]
  before_action :set_home
  verify_authorized
  verify_authorized_scoped only: %i[index]

  def index
    authorize! @home, to: :read?, with: HomePolicy
    @pagy, @stock_levels = pagy(:offset, authorized_scope(@home.stock_levels, type: :active_record_relation, as: :read, with: StockLevelPolicy).order(:id).preload({supply_item: {owner: {owned_homes: :memberships}}}), limit: PAGE_LIMIT)
    new_stock_level = @home.stock_levels.build
    @can_create_stock_levels = allowed_to?(:stock?, new_stock_level, with: StockLevelPolicy)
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

  def load_reference_options
    @stock_level_supply_item_id_options = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy)
      .where(id: @stock_level.supply_item_id).pluck(:name, :id)
  end
end
