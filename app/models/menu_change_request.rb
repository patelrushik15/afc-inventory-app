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
    event :approve do
      transitions from: :requested, to: :approved, after: :apply_to_planned_meal
    end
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

  private

  # Approving stamps the decision and replaces this home's planned meal recipes with the proposed ones.
  # AASM runs this inside the event's transaction (requires_lock reloads and locks the request first),
  # so a refused meal update rolls the status back too. The standard menu cycle and other homes'
  # weekly menus are separate records and stay unchanged.
  def apply_to_planned_meal
    self.decided_at = Time.current
    planned_meal.main_recipe = proposed_main_recipe if proposed_main_recipe
    planned_meal.alternative_recipe = proposed_alternative_recipe if proposed_alternative_recipe
    planned_meal.save!
  end

  # A request proposes a main recipe, an alternative recipe, or both.
  def proposes_a_recipe
    return if proposed_main_recipe || proposed_alternative_recipe

    errors.add(:proposed_main_recipe, :no_recipe_proposed)
  end
end
