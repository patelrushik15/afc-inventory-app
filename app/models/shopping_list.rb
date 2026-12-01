class ShoppingList < ApplicationRecord
  include AASM

  aasm :status, column: :status, no_direct_assignment: true do
    state :draft, initial: true
    state :approved
  end

  attr_readonly :home_id
  belongs_to :home
  has_one :purchase_order, dependent: :restrict_with_error
  has_many :lines, class_name: "ShoppingListLine", dependent: :delete_all

  scope :newest_first, -> { order(week_of: :desc, id: :desc) }

  validates :week_of, presence: true
  validates :week_of, uniqueness: {scope: :home_id}

  def approve
    Kernel.raise NotImplementedError,
      "shopping_list.status.approve is not written yet. README.md describes it; spec/models/shopping_list_state_machine_spec.rb covers it and has a placeholder example for the rest."
  end

  def approve!
    Kernel.raise NotImplementedError,
      "shopping_list.status.approve is not written yet. README.md describes it; spec/models/shopping_list_state_machine_spec.rb covers it and has a placeholder example for the rest."
  end

  def may_approve?
    Kernel.raise NotImplementedError,
      "shopping_list.status.approve is not written yet. README.md describes it; spec/models/shopping_list_state_machine_spec.rb covers it and has a placeholder example for the rest."
  end
end
