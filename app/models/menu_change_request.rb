class MenuChangeRequest < ApplicationRecord
  include AASM

  normalizes :reason, with: ->(value) { StripAttributes.strip(value, allow_empty: true) }

  # A page's button fires this machine's events, so each event's bang method first locks and reloads
  # its record. A request that loaded an older state decides from the stored one, and is refused when
  # the event cannot leave it. Save a record's other changes before calling a bang method on it,
  # because locking a record with unsaved changes raises.
  aasm :status, column: :status, no_direct_assignment: true, requires_lock: true do
    state :requested, initial: true
    state :approved
    state :rejected
    event :reject do
      transitions from: :requested, to: :rejected, after: -> { self.decided_at = Time.current }
    end
  end

  attr_readonly :planned_meal_id, :requested_by_id
  belongs_to :planned_meal
  belongs_to :requested_by, class_name: "User"
  belongs_to :proposed_main_recipe, class_name: "Recipe", optional: true
  belongs_to :proposed_alternative_recipe, class_name: "Recipe", optional: true

  scope :awaiting_decision, -> { where(status: "requested") }

  validates :reason, presence: true
  validate :proposes_a_recipe

  def approve
    Kernel.raise NotImplementedError,
      "menu_change_request.status.approve is not written yet. README.md describes it; spec/models/menu_change_request_state_machine_spec.rb covers it and has a placeholder example for the rest."
  end

  def approve!
    Kernel.raise NotImplementedError,
      "menu_change_request.status.approve is not written yet. README.md describes it; spec/models/menu_change_request_state_machine_spec.rb covers it and has a placeholder example for the rest."
  end

  def may_approve?
    Kernel.raise NotImplementedError,
      "menu_change_request.status.approve is not written yet. README.md describes it; spec/models/menu_change_request_state_machine_spec.rb covers it and has a placeholder example for the rest."
  end

  private

  # The Plan leaves the Validation menu_change_request.proposes_a_recipe to you
  # (/application/entities/11/validations/0 in .firstdraft/submitted-foundation-plan.json).
  # Add an error when a record breaks it. Its spec belongs in spec/models/menu_change_request_spec.rb;
  # README.md lists it under Behavior to write.
  def proposes_a_recipe
  end
end
