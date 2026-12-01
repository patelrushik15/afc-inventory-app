# Cancel order: one form whose required reason is saved as the order is cancelled, in one step. House Manager or
# Owner of the order's home, through the generated cancel button's authorization.
class PurchaseOrders::CancellationsController < ApplicationController
  before_action :authenticate
  before_action :set_purchase_order
  verify_authorized
  before_action :authorize_cancelling
  before_action :refuse_unless_cancellable
  before_action :load_lines

  def new
  end

  def create
    if @purchase_order.cancel_with_reason(params.fetch(:purchase_order, {}).permit(:cancel_reason)[:cancel_reason])
      redirect_to purchase_order_path(@purchase_order), status: :see_other, success: t(".success")
    elsif @purchase_order.errors.of_kind?(:base, :not_cancellable)
      redirect_to purchase_order_path(@purchase_order), status: :see_other, alert: @purchase_order.errors.full_messages.to_sentence
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  def set_purchase_order
    @purchase_order = authorized_scope(PurchaseOrder.all, type: :active_record_relation, as: :read, with: PurchaseOrderPolicy)
      .preload(:shopping_list, home: :memberships)
      .find(params.expect(:purchase_order_id))
  end

  def authorize_cancelling
    authorize! @purchase_order, to: :read?, with: PurchaseOrderPolicy
    authorize! @purchase_order, to: :decide?, with: PurchaseOrderPolicy
  end

  def load_lines
    @received_lines, @pending_lines = authorized_scope(@purchase_order.shopping_list.lines, type: :active_record_relation, as: :read, with: ShoppingListLinePolicy)
      .order(:id).preload(:supply_item).partition { |line| !OrderReceipt.pending?(line) }
  end

  def refuse_unless_cancellable
    return if @purchase_order.may_cancel?

    redirect_to purchase_order_path(@purchase_order), status: :see_other,
      alert: t("purchase_orders.cancellations.not_cancellable", state: @purchase_order.aasm(:status).human_state)
  end
end
