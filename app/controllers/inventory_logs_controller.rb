class InventoryLogsController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate
  before_action :set_inventory_log, only: %i[edit update destroy]
  verify_authorized
  skip_verify_authorized only: %i[index]
  verify_authorized_scoped only: %i[index]

  def index
    relation = authorized_scope(InventoryLog.all, type: :active_record_relation, as: :read, with: InventoryLogPolicy).newest_first.preload({home: :memberships}, {supply_item: {owner: {owned_homes: :memberships}}})
    @pagy, @inventory_logs = pagy(:offset, relation, limit: PAGE_LIMIT)
  end

  def show
    @inventory_log = authorized_scope(InventoryLog.all, type: :active_record_relation, as: :read, with: InventoryLogPolicy).preload({home: :memberships}, :logged_by, {meal_service: {planned_meal: {weekly_menu: {home: :memberships}}}}, {purchase_order: [{home: :memberships}, :shopping_list]}, {supply_item: {owner: {owned_homes: :memberships}}}).find(params.expect(:id))
    authorize! @inventory_log, to: :read?, with: InventoryLogPolicy
  end

  def edit
    authorize! @inventory_log, to: :manage?, with: InventoryLogPolicy
  end

  def update
    authorize! @inventory_log, to: :manage?, with: InventoryLogPolicy
    if @inventory_log.update(inventory_log_params)
      redirect_to inventory_log_path(@inventory_log), status: :see_other,
        success: t(".success")
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    authorize! @inventory_log, to: :destroy?, with: InventoryLogPolicy
    @inventory_log.destroy!
    redirect_to inventory_logs_path, status: :see_other,
      success: t(".success")
  rescue ActiveRecord::RecordNotDestroyed => error
    redirect_to inventory_log_path(@inventory_log), alert: error.record.errors.full_messages.to_sentence, status: :see_other
  end

  private

  def set_inventory_log
    @inventory_log = authorized_scope(InventoryLog.all, type: :active_record_relation, as: :manage, with: InventoryLogPolicy).preload(:home).find(params.expect(:id))
  end

  def inventory_log_params
    params.expect(inventory_log: [:kind, :quantity, :cost, :logged_on, :note])
  end
end
