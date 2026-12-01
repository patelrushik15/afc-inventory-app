# Records what arrived for a placed or partially received order.
#
# Each row becomes one Received inventory log linked to the order (logged by the person receiving, today);
# the log's own callbacks raise the home's on hand and create a stock level when the home has none. A row for
# an item on the order adds its quantity to that line's received quantity, which may go above the order
# quantity (over-delivery is accepted, and such a line counts as received). Then:
# - Order Received (mode :full) fires receive!, so the order is Received whatever the rows were;
# - Split Receipt (mode :split) needs at least one row, and fires receive! when no line remains pending,
#   otherwise receive_part!.
# Everything happens in one transaction with the order locked; any refused row refuses all of them.
class OrderReceipt
  include ActiveModel::Model

  Row = Data.define(:supply_item, :quantity, :cost, :errors) do
    def initialize(supply_item:, quantity:, cost: nil, errors: [])
      super
    end
  end

  attr_reader :purchase_order, :received_by, :logs

  def initialize(purchase_order, received_by:)
    @purchase_order = purchase_order
    @received_by = received_by
    @logs = []
  end

  def self.human_attribute_name(attribute, options = {})
    I18n.t("activemodel.attributes.order_receipt.#{attribute}", default: attribute.to_s.humanize)
  end

  def lines
    purchase_order.shopping_list.lines.order(:id).preload(:supply_item)
  end

  def pending_lines
    lines.select { |line| self.class.pending?(line) }
  end

  def self.pending?(line)
    line.received_quantity < line.order_quantity
  end

  def self.remaining(line)
    [line.order_quantity - line.received_quantity, 0].max
  end

  # The rows Order Received logs with no edits: each still-pending line for its remaining quantity.
  def remaining_rows
    pending_lines.map { |line| Row.new(supply_item: line.supply_item, quantity: self.class.remaining(line)) }
  end

  def receivable?
    purchase_order.may_receive?
  end

  # Logs exactly the given rows. Returns true when every log was saved and the order moved on; otherwise
  # nothing is saved, errors are on this object, and each refused row's log in #logs carries its errors.
  def log(rows, mode: :full)
    raise ArgumentError, "unknown mode #{mode.inspect}" unless %i[full split].include?(mode)

    if mode == :split && rows.empty?
      errors.add(:base, :nothing_checked)
      return false
    end

    saved = false
    ActiveRecord::Base.transaction do
      purchase_order.lock!
      unless receivable?
        errors.add(:base, :not_receivable)
        raise ActiveRecord::Rollback
      end

      @logs = rows.map { |row| build_log(row) }
      @logs.each(&:save)
      raise ActiveRecord::Rollback if @logs.any? { |log| log.errors.any? }

      lines_by_item = purchase_order.shopping_list.lines.lock.preload(:supply_item, :shopping_list).index_by(&:supply_item_id)
      @logs.each do |log|
        line = lines_by_item[log.supply_item_id] or next
        line.update!(received_quantity: line.received_quantity + log.quantity)
      end

      if mode == :full || lines_by_item.values.none? { |line| self.class.pending?(line) }
        purchase_order.receive!
      else
        purchase_order.receive_part!
      end
      saved = true
    end
    saved
  end

  def refused_logs
    logs.select { |log| log.errors.any? }
  end

  private

  def build_log(row)
    purchase_order.receipt_logs.build(kind: "received", home: purchase_order.home, supply_item: row.supply_item,
      quantity: row.quantity, cost: row.cost.presence, logged_by: received_by, logged_on: Date.current, note: log_note)
  end

  def log_note
    I18n.t("order_receipt.log_note", week: I18n.l(purchase_order.shopping_list.week_of, format: :full_date))
  end
end
