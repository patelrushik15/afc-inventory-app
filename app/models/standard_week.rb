class StandardWeek < ApplicationRecord
  normalizes :name, with: ->(value) { StripAttributes.strip(value, allow_empty: true) }

  attr_readonly :owner_id
  belongs_to :owner, class_name: "User"
  has_many :standard_meals, dependent: :delete_all
  has_many :weekly_menus, dependent: :nullify

  scope :by_week_number, -> { order(week_number: :asc, id: :asc) }

  validates :name, presence: true
  validates :week_number, numericality: {only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: 2147483647}
  validates :week_number, uniqueness: {scope: :owner_id}
end
