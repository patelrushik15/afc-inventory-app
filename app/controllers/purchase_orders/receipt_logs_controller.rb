class PurchaseOrders::ReceiptLogsController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate
  before_action :set_purchase_order
  verify_authorized
  verify_authorized_scoped only: %i[index]

  def index
    authorize! @purchase_order, to: :read?, with: PurchaseOrderPolicy
    @pagy, @receipt_logs = pagy(:offset, authorized_scope(@purchase_order.receipt_logs, type: :active_record_relation, as: :read, with: InventoryLogPolicy).order(:id).preload({home: :memberships}, {supply_item: {owner: {owned_homes: :memberships}}}), limit: PAGE_LIMIT)
  end

  private

  def set_purchase_order
    @purchase_order = authorized_scope(PurchaseOrder.all, type: :active_record_relation, as: :read, with: PurchaseOrderPolicy).preload({home: :memberships}).find(params.expect(:purchase_order_id))
  end
end
