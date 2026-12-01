class ShoppingList < ApplicationRecord
  include AASM

  # A page's button fires this machine's events, so each event's bang method first locks and reloads
  # its record. A request that loaded an older state decides from the stored one, and is refused when
  # the event cannot leave it. Save a record's other changes before calling a bang method on it,
  # because locking a record with unsaved changes raises.
  aasm :status, column: :status, no_direct_assignment: true, requires_lock: true do
    state :draft, initial: true
    state :approved
    event :approve do
      transitions from: :draft, to: :approved, after: :open_purchase_order
    end
  end

  attr_readonly :home_id
  belongs_to :home
  has_one :purchase_order, dependent: :restrict_with_error
  has_many :lines, class_name: "ShoppingListLine", dependent: :delete_all

  scope :newest_first, -> { order(week_of: :desc, id: :desc) }

  validates :week_of, presence: true
  validates :week_of, uniqueness: {scope: :home_id}

  private

  # Approving stamps approved_at and opens the home's pending order for this list. AASM runs this
  # inside the event's transaction, so a refused order rolls the approval back too.
  def open_purchase_order
    self.approved_at = Time.current
    create_purchase_order!(home: home)
  end
end
