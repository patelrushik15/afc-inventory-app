# Shared by Order Received and Split Receipt: finds the order through the read scope, admits any staff member of
# its home (the generated receive button's authorization), and sends a Received or Cancelled order back to its page.
module PurchaseOrderReceiving
  extend ActiveSupport::Concern

  included do
    before_action :authenticate
    before_action :set_purchase_order
    verify_authorized
    before_action :authorize_receiving
    before_action :refuse_unless_receivable
    before_action :build_receipt
  end

  private

  def set_purchase_order
    @purchase_order = authorized_scope(PurchaseOrder.all, type: :active_record_relation, as: :read, with: PurchaseOrderPolicy)
      .preload(:shopping_list, home: :memberships)
      .find(params.expect(:purchase_order_id))
  end

  def authorize_receiving
    authorize! @purchase_order, to: :read?, with: PurchaseOrderPolicy
    receipt_log = @purchase_order.home.inventory_logs.build(kind: "received", logged_by: current_account, purchase_order: @purchase_order)
    authorize! receipt_log, to: :read?, with: InventoryLogPolicy
  end

  def refuse_unless_receivable
    return if @purchase_order.may_receive?

    redirect_to purchase_order_path(@purchase_order), status: :see_other,
      alert: t("purchase_orders.receiving.not_receivable", state: @purchase_order.aasm(:status).human_state)
  end

  def build_receipt
    @receipt = OrderReceipt.new(@purchase_order, received_by: current_account)
    @home = @purchase_order.home
    @week = l(@purchase_order.shopping_list.week_of, format: :month_day)
  end

  # Supply items a receipt may add and accept: the home owner's catalog, as this person may read it.
  def catalog
    authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy)
      .where(owner_id: @home.owner_id)
  end

  def load_received_lines
    @received_lines = @receipt.lines.reject { |line| OrderReceipt.pending?(line) }
  end

  # Messages for each row from its log's errors, in row order.
  def row_errors(index)
    log = @receipt.logs[index]
    return [] if log.nil?

    log.errors.full_messages_for(:quantity) + log.errors.full_messages_for(:cost) + log.errors.full_messages_for(:supply_item)
  end
end
