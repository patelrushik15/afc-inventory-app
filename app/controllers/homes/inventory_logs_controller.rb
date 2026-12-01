class Homes::InventoryLogsController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate, only: %i[index new create]
  before_action :set_home
  verify_authorized
  verify_authorized_scoped only: %i[index]

  def index
    authorize! @home, to: :read?, with: HomePolicy
    @pagy, @inventory_logs = pagy(:offset, authorized_scope(@home.inventory_logs, type: :active_record_relation, as: :read, with: InventoryLogPolicy).newest_first.preload({supply_item: {owner: {owned_homes: :memberships}}}), limit: PAGE_LIMIT)
    new_inventory_log = @home.inventory_logs.build
    new_inventory_log.logged_by = current_account
    @can_create_inventory_logs = allowed_to?(:read?, new_inventory_log, with: InventoryLogPolicy)
  end

  def new
    authorize! @home, to: :read?, with: HomePolicy
    @inventory_log = @home.inventory_logs.build
    @inventory_log.logged_by = current_account
    # The dashboard's Log usage and Log received open this form with the kind chosen.
    @inventory_log.kind = params[:kind] if InventoryLog.kinds.key?(params[:kind])
    # The inventory's per-row buttons also choose the item, from the home owner's catalog as this person may read it.
    if params[:supply_item_id].present?
      @inventory_log.supply_item = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy)
        .find_by(id: params[:supply_item_id], owner_id: @home.owner_id)
    end
    authorize! @inventory_log, to: :read?, with: InventoryLogPolicy
    load_reference_options
  end

  def create
    authorize! @home, to: :read?, with: HomePolicy
    @inventory_log = @home.inventory_logs.build(inventory_log_params)
    @inventory_log.logged_by = current_account
    authorize! @inventory_log, to: :read?, with: InventoryLogPolicy
    @inventory_log.supply_item = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy).find(inventory_log_params[:supply_item_id]) if inventory_log_params[:supply_item_id].present?
    if @inventory_log.save
      redirect_to home_inventory_logs_path(@home), status: :see_other,
        success: t(".success")
    else
      load_reference_options
      render :new, status: :unprocessable_content
    end
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def new_supply_item_options
    authorize! @home, to: :read?, with: HomePolicy
    @inventory_log = @home.inventory_logs.build
    @inventory_log.logged_by = current_account
    authorize! @inventory_log, to: :read?, with: InventoryLogPolicy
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

  def inventory_log_params
    params.expect(inventory_log: [:supply_item_id, :kind, :quantity, :cost, :logged_on, :note])
  end

  def load_reference_options
    @inventory_log_supply_item_id_options = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy)
      .where(id: @inventory_log.supply_item_id).pluck(:name, :id)
  end
end
