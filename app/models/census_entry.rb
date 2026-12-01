class CensusEntry < ApplicationRecord
  attribute :effective_on, default: -> { Date.current }

  attr_readonly :home_id, :recorded_by_id
  belongs_to :home
  belongs_to :recorded_by, class_name: "User"

  scope :newest_first, -> { order(effective_on: :desc, id: :desc) }

  validates :effective_on, presence: true
  validates :resident_count, numericality: {only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 2147483647}
end
