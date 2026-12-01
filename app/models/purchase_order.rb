class PurchaseOrder < ApplicationRecord
  include AASM

  normalizes :cancel_reason, with: ->(value) { StripAttributes.strip(value) }

  # A page's button fires this machine's events, so each event's bang method first locks and reloads
  # its record. A request that loaded an older state decides from the stored one, and is refused when
  # the event cannot leave it. Save a record's other changes before calling a bang method on it,
  # because locking a record with unsaved changes raises.
  aasm :status, column: :status, no_direct_assignment: true, requires_lock: true do
    state :pending, initial: true
    state :placed
    state :partially_received
    state :received
    state :cancelled
    event :place do
      transitions from: :pending, to: :placed, after: -> { self.placed_at = Time.current }
    end
    event :receive_part do
      transitions from: [:placed, :partially_received], to: :partially_received
    end
    event :cancel do
      transitions from: [:pending, :placed, :partially_received], to: :cancelled, after: -> { self.cancelled_at = Time.current }
    end
    event :receive do
      transitions from: [:placed, :partially_received], to: :received, after: -> { self.received_at = Time.current }
    end
  end

  attr_readonly :home_id, :shopping_list_id
  belongs_to :home
  belongs_to :shopping_list
  validates :shopping_list, uniqueness: true, allow_nil: true
  has_many :receipt_logs, class_name: "InventoryLog", dependent: :restrict_with_error

  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  validates :cancel_reason, presence: true, if: :cancel_reason_required_when_cancelled_condition?

  # The Cancel order form: saves the reason and fires cancel! in one transaction with the order locked.
  # A blank reason, or an order that can no longer be cancelled, leaves it unchanged and returns false with
  # the error on cancel_reason or base. Lines still pending are what the cancellation drops; received lines,
  # their receipt logs, and on hand stay as they are.
  def cancel_with_reason(reason)
    cancelled = false
    transaction do
      lock!
      unless may_cancel?
        errors.add(:base, :not_cancellable)
        raise ActiveRecord::Rollback
      end

      self.cancel_reason = reason
      if cancel_reason.blank?
        errors.add(:cancel_reason, :blank)
        raise ActiveRecord::Rollback
      end
      save!
      cancel!
      cancelled = true
    end
    cancelled
  end

  # Lines whose received quantity is below their order quantity.
  def pending_lines
    shopping_list.lines.where(ShoppingListLine.arel_table[:received_quantity].lt(ShoppingListLine.arel_table[:order_quantity]))
  end

  private

  def cancel_reason_required_when_cancelled_condition?
    status == "cancelled"
  end
end
