class PurchaseOrdersController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate
  before_action :set_purchase_order, only: %i[edit update]
  verify_authorized
  skip_verify_authorized only: %i[index]
  verify_authorized_scoped only: %i[index show]

  def index
    relation = authorized_scope(PurchaseOrder.all, type: :active_record_relation, as: :read, with: PurchaseOrderPolicy).newest_first.preload({home: :memberships}, {shopping_list: [{home: :memberships}, {lines: :supply_item}]})
    @pagy, @purchase_orders = pagy(:offset, relation, limit: PAGE_LIMIT)
  end

  def show
    @purchase_order = authorized_scope(PurchaseOrder.all, type: :active_record_relation, as: :read, with: PurchaseOrderPolicy).preload({home: :memberships}, {shopping_list: [{home: :memberships}, {lines: :supply_item}]}).find(params.expect(:id))
    authorize! @purchase_order, to: :read?, with: PurchaseOrderPolicy
    @lines = authorized_scope(@purchase_order.shopping_list.lines, type: :active_record_relation, as: :read, with: ShoppingListLinePolicy).order(:id).preload(:supply_item).to_a
    @receipt_logs_pagy, @receipt_logs = pagy(:countless, authorized_scope(@purchase_order.receipt_logs, type: :active_record_relation, as: :read, with: InventoryLogPolicy).order(:id).preload({home: :memberships}, {supply_item: {owner: {owned_homes: :memberships}}}), page: 1, limit: 5)
  end

  def edit
    authorize! @purchase_order, to: :decide?, with: PurchaseOrderPolicy
  end

  def update
    authorize! @purchase_order, to: :decide?, with: PurchaseOrderPolicy
    if @purchase_order.update(purchase_order_params)
      redirect_to purchase_order_path(@purchase_order), status: :see_other,
        success: t(".success")
    else
      render :edit, status: :unprocessable_content
    end
  end

  def place
    @purchase_order = authorized_scope(PurchaseOrder.all, type: :active_record_relation, as: :read, with: PurchaseOrderPolicy).preload({home: :memberships}).find(params.expect(:id))
    authorize! @purchase_order, to: :read?, with: PurchaseOrderPolicy
    authorize! @purchase_order, to: :decide?, with: PurchaseOrderPolicy
    @purchase_order.place!
    destination = PurchaseOrderPolicy.new(@purchase_order, user: current_account).apply(:read?) ? purchase_order_path(@purchase_order) : purchase_orders_path
    redirect_to destination, status: :see_other,
      success: t(".success")
  rescue AASM::InvalidTransition
    destination = PurchaseOrderPolicy.new(@purchase_order, user: current_account).apply(:read?) ? purchase_order_path(@purchase_order) : purchase_orders_path
    redirect_to destination, alert: t(".refused"), status: :see_other
  rescue ActiveRecord::RecordInvalid => error
    redirect_to purchase_order_path(@purchase_order), alert: error.record.errors.full_messages.to_sentence, status: :see_other
  end

  def receive_part
    @purchase_order = authorized_scope(PurchaseOrder.all, type: :active_record_relation, as: :read, with: PurchaseOrderPolicy).preload({home: :memberships}).find(params.expect(:id))
    authorize! @purchase_order, to: :read?, with: PurchaseOrderPolicy
    @purchase_order.receive_part!
    destination = PurchaseOrderPolicy.new(@purchase_order, user: current_account).apply(:read?) ? purchase_order_path(@purchase_order) : purchase_orders_path
    redirect_to destination, status: :see_other,
      success: t(".success")
  rescue AASM::InvalidTransition
    destination = PurchaseOrderPolicy.new(@purchase_order, user: current_account).apply(:read?) ? purchase_order_path(@purchase_order) : purchase_orders_path
    redirect_to destination, alert: t(".refused"), status: :see_other
  rescue ActiveRecord::RecordInvalid => error
    redirect_to purchase_order_path(@purchase_order), alert: error.record.errors.full_messages.to_sentence, status: :see_other
  end

  def cancel
    @purchase_order = authorized_scope(PurchaseOrder.all, type: :active_record_relation, as: :read, with: PurchaseOrderPolicy).preload({home: :memberships}).find(params.expect(:id))
    authorize! @purchase_order, to: :read?, with: PurchaseOrderPolicy
    authorize! @purchase_order, to: :decide?, with: PurchaseOrderPolicy
    @purchase_order.cancel!
    destination = PurchaseOrderPolicy.new(@purchase_order, user: current_account).apply(:read?) ? purchase_order_path(@purchase_order) : purchase_orders_path
    redirect_to destination, status: :see_other,
      success: t(".success")
  rescue AASM::InvalidTransition
    destination = PurchaseOrderPolicy.new(@purchase_order, user: current_account).apply(:read?) ? purchase_order_path(@purchase_order) : purchase_orders_path
    redirect_to destination, alert: t(".refused"), status: :see_other
  rescue ActiveRecord::RecordInvalid => error
    redirect_to purchase_order_path(@purchase_order), alert: error.record.errors.full_messages.to_sentence, status: :see_other
  end

  def receive
    @purchase_order = authorized_scope(PurchaseOrder.all, type: :active_record_relation, as: :read, with: PurchaseOrderPolicy).preload({home: :memberships}).find(params.expect(:id))
    authorize! @purchase_order, to: :read?, with: PurchaseOrderPolicy
    # The one-click Order Received: logs every still-pending line for its remaining quantity, then receive!.
    receipt = OrderReceipt.new(@purchase_order, received_by: current_account)
    unless receipt.log(receipt.remaining_rows, mode: :full)
      refusal = receipt.errors.of_kind?(:base, :not_receivable) ? t(".refused") : receipt.refused_logs.flat_map { |log| log.errors.full_messages }.to_sentence
      return redirect_to(purchase_order_path(@purchase_order), alert: refusal, status: :see_other)
    end
    destination = PurchaseOrderPolicy.new(@purchase_order, user: current_account).apply(:read?) ? purchase_order_path(@purchase_order) : purchase_orders_path
    redirect_to destination, status: :see_other,
      success: t(".success")
  rescue AASM::InvalidTransition
    destination = PurchaseOrderPolicy.new(@purchase_order, user: current_account).apply(:read?) ? purchase_order_path(@purchase_order) : purchase_orders_path
    redirect_to destination, alert: t(".refused"), status: :see_other
  rescue ActiveRecord::RecordInvalid => error
    redirect_to purchase_order_path(@purchase_order), alert: error.record.errors.full_messages.to_sentence, status: :see_other
  end

  private

  def set_purchase_order
    @purchase_order = authorized_scope(PurchaseOrder.all, type: :active_record_relation, as: :decide, with: PurchaseOrderPolicy).preload({home: :memberships}).find(params.expect(:id))
  end

  def purchase_order_params
    params.expect(purchase_order: [:cancel_reason])
  end
end
