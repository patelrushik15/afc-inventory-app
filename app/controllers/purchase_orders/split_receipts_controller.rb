# Split Receipt for one order: a checklist of its still-pending lines. Log Receipt logs only the checked lines
# (at least one), each for its entered quantity and optional cost; the rest stay pending.
class PurchaseOrders::SplitReceiptsController < ApplicationController
  include PurchaseOrderReceiving

  ChecklistRow = Data.define(:line, :checked, :quantity, :cost, :errors)

  def new
    @rows = @receipt.pending_lines.map do |line|
      ChecklistRow.new(line:, checked: false, quantity: OrderReceipt.remaining(line), cost: nil, errors: [])
    end
    load_received_lines
  end

  def create
    @rows = submitted_rows
    checked = @rows.select(&:checked)
    receipt_rows = checked.map { |row| OrderReceipt::Row.new(supply_item: row.line.supply_item, quantity: row.quantity, cost: row.cost) }
    if @receipt.log(receipt_rows, mode: :split)
      redirect_to purchase_order_path(@purchase_order), status: :see_other,
        success: t(".success", count: receipt_rows.size, week: @week)
    elsif @receipt.errors.of_kind?(:base, :not_receivable)
      redirect_to purchase_order_path(@purchase_order), status: :see_other, alert: @receipt.errors.full_messages.to_sentence
    else
      errors_by_line = checked.each_with_index.to_h { |row, index| [row.line.id, row_errors(index)] }
      @rows = @rows.map { |row| row.with(errors: errors_by_line.fetch(row.line.id, [])) }
      load_received_lines
      render :new, status: :unprocessable_content
    end
  end

  private

  # One row per still-pending line, with what was entered for it. A line ID that is not on this order is refused.
  def submitted_rows
    entries = params.fetch(:split_receipt, {}).permit(lines: {}).fetch(:lines, {}).to_h
    lines = @receipt.lines.index_by(&:id)
    entries.each_key { |line_id| lines.fetch(line_id) { raise ActiveRecord::RecordNotFound } }
    @receipt.pending_lines.map do |line|
      entry = entries.fetch(line.id, {})
      ChecklistRow.new(line:, checked: entry["received"] == "1", quantity: entry.fetch("quantity", OrderReceipt.remaining(line)),
        cost: entry["cost"], errors: [])
    end
  end
end
