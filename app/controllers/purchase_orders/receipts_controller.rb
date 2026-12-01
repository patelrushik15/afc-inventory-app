# Order Received for one order: confirmation (new) → Log Receipt, or Edit the rows → Log Receipt.
# Nothing is saved until create. The Edit screen carries its rows in the query string; its Remove and Add
# buttons post to revise, which redirects back to Edit with the revised rows.
class PurchaseOrders::ReceiptsController < ApplicationController
  include PurchaseOrderReceiving

  def new
    @rows = @receipt.remaining_rows
    load_received_lines
  end

  def edit
    @rows = submitted_rows || @receipt.remaining_rows
    load_add_options
  end

  def revise
    rows = submitted_rows || []
    rows.delete_at(Integer(params[:remove], 10)) if params[:remove].to_s.match?(/\A\d+\z/)
    if params[:add].present? && receipt_params[:add_supply_item_id].present?
      rows << OrderReceipt::Row.new(supply_item: catalog.find(receipt_params[:add_supply_item_id]),
        quantity: receipt_params[:add_quantity], cost: receipt_params[:add_cost])
    end
    redirect_to edit_purchase_order_receipt_path(@purchase_order, receipt: {edited: 1, rows: rows_param(rows)}), status: :see_other
  end

  # Log Receipt from the confirmation (no rows submitted: every remaining line) or from Edit (exactly its rows).
  def create
    edited_rows = submitted_rows
    rows = edited_rows || @receipt.remaining_rows
    if @receipt.log(rows, mode: :full)
      redirect_to purchase_order_path(@purchase_order), status: :see_other,
        success: t(".success", count: rows.size, week: @week)
    elsif @receipt.errors.of_kind?(:base, :not_receivable)
      redirect_to purchase_order_path(@purchase_order), status: :see_other, alert: @receipt.errors.full_messages.to_sentence
    else
      @rows = rows.each_with_index.map { |row, index| row.with(errors: row_errors(index)) }
      load_add_options
      render :edit, status: :unprocessable_content
    end
  end

  private

  def receipt_params
    @receipt_params ||= params.fetch(:receipt, {}).permit(:edited, :add_supply_item_id, :add_quantity, :add_cost,
      rows: [:supply_item_id, :quantity, :cost])
  end

  # The Edit screen's rows, or nil when the person has not opened Edit (an edited list can be empty).
  def submitted_rows
    return if receipt_params[:edited].blank?

    rows = receipt_params[:rows] || []
    rows = rows.values if rows.respond_to?(:values) && !rows.is_a?(Array)
    items = catalog.where(id: rows.pluck(:supply_item_id)).index_by(&:id)
    rows.map do |row|
      OrderReceipt::Row.new(supply_item: items.fetch(row[:supply_item_id]) { raise ActiveRecord::RecordNotFound },
        quantity: row[:quantity], cost: row[:cost])
    end
  end

  def rows_param(rows)
    rows.map do |row|
      {supply_item_id: row.supply_item.id, quantity: helpers.quantity_text(row.quantity), cost: row.cost.to_s}
    end
  end

  def load_add_options
    @add_options = catalog.order(:name, :id).pluck(:name, :id)
  end
end
