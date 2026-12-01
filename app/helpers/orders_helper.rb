module OrdersHelper
  # "Maple House · week of Dec 7"
  def order_label(purchase_order)
    t("purchase_orders.label", home: purchase_order.home.name, week: l(purchase_order.shopping_list.week_of, format: :month_day))
  end

  # "0 of 2 received", "10 of 10 received", or "12 of 10 received (+2 extra)".
  def received_text(line)
    text = t("purchase_orders.line.received", received: quantity_text(line.received_quantity), ordered: quantity_text(line.order_quantity))
    extra = line.received_quantity - line.order_quantity
    extra.positive? ? t("purchase_orders.line.received_extra", text:, extra: quantity_text(extra)) : text
  end

  # Pending, Received, or Cancelled (a pending line of a cancelled order).
  def line_status(purchase_order, line)
    key = if !OrderReceipt.pending?(line) then "received"
    elsif purchase_order.cancelled? then "cancelled"
    else "pending"
    end
    t("purchase_orders.line.status.#{key}")
  end

  # The muted line under an order on the Orders list.
  def order_summary(purchase_order)
    lines = purchase_order.shopping_list.lines
    received = lines.reject { |line| OrderReceipt.pending?(line) }
    case purchase_order.aasm(:status).current_state
    when :pending
      t("purchase_orders.summary.pending", date: l(purchase_order.created_at.to_date, format: :month_day))
    when :placed, :partially_received
      progress = t("purchase_orders.summary.progress", count: lines.size, received: received.size)
      progress = t("purchase_orders.summary.received_items", progress:, items: received.map { |line| line.supply_item.name }.to_sentence) if received.any?
      t("purchase_orders.summary.open", state: purchase_order.aasm(:status).human_state, progress:)
    when :received
      purchase_order.placed_at ? t("purchase_orders.summary.placed", date: l(purchase_order.placed_at.to_date, format: :month_day)) : ""
    when :cancelled
      date = purchase_order.cancelled_at ? l(purchase_order.cancelled_at.to_date, format: :month_day) : ""
      t("purchase_orders.summary.cancelled", date:, reason: purchase_order.cancel_reason)
    end
  end
end
