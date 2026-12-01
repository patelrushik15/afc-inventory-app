class StockLevelsController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate
  before_action :set_stock_level, only: %i[edit update]
  verify_authorized
  skip_verify_authorized only: %i[index]
  verify_authorized_scoped only: %i[index]

  def index
    relation = authorized_scope(StockLevel.all, type: :active_record_relation, as: :read, with: StockLevelPolicy).order(:id).preload({home: :memberships}, {supply_item: {owner: {owned_homes: :memberships}}})
    @pagy, @stock_levels = pagy(:offset, relation, limit: PAGE_LIMIT)
  end

  def show
    @stock_level = authorized_scope(StockLevel.all, type: :active_record_relation, as: :read, with: StockLevelPolicy).preload({home: :memberships}, {supply_item: {owner: {owned_homes: :memberships}}}).find(params.expect(:id))
    authorize! @stock_level, to: :read?, with: StockLevelPolicy
  end

  def edit
    authorize! @stock_level, to: :manage?, with: StockLevelPolicy
  end

  def update
    authorize! @stock_level, to: :manage?, with: StockLevelPolicy
    if @stock_level.update(stock_level_params)
      redirect_to stock_level_path(@stock_level), status: :see_other,
        success: t(".success")
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @stock_level = authorized_scope(StockLevel.all, type: :active_record_relation, as: :stock, with: StockLevelPolicy).preload({home: :memberships}).find(params.expect(:id))
    authorize! @stock_level, to: :stock?, with: StockLevelPolicy
    @stock_level.destroy!
    # Remove is offered on the home's inventory; the item's logs stay.
    redirect_to home_stock_levels_path(@stock_level.home), status: :see_other,
      success: t(".success")
  end

  private

  def set_stock_level
    @stock_level = authorized_scope(StockLevel.all, type: :active_record_relation, as: :manage, with: StockLevelPolicy).preload(:home).find(params.expect(:id))
  end

  def stock_level_params
    params.expect(stock_level: [:on_hand, :buffer_quantity, :pack_size, :minimum_order_quantity, :expected_weekly_usage])
  end
end
