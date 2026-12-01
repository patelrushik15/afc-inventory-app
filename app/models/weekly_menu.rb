class WeeklyMenu < ApplicationRecord
  attr_readonly :home_id
  belongs_to :home
  belongs_to :standard_week, optional: true
  has_many :planned_meals, dependent: :destroy

  scope :newest_first, -> { order(week_of: :desc, id: :desc) }

  validates :week_of, presence: true
  validates :week_of, uniqueness: {scope: :home_id}
end
