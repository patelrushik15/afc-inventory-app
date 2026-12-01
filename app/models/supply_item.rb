class SupplyItem < ApplicationRecord
  normalizes :name, :unit, with: ->(value) { StripAttributes.strip(value, allow_empty: true) }

  enum :storage_type,
    {
      "pantry" => "pantry",
      "refrigerated" => "refrigerated",
      "frozen" => "frozen",
      "household" => "household"
    },
    validate: true,
    prefix: true
  validates :storage_type, presence: true

  attr_readonly :owner_id
  belongs_to :owner, class_name: "User"
  has_many :recipe_ingredients, dependent: :restrict_with_error
  has_many :stock_levels, dependent: :restrict_with_error
  has_many :inventory_logs, dependent: :restrict_with_error
  has_many :shopping_list_lines, dependent: :restrict_with_error

  validates :name, presence: true
  validates :unit, presence: true
  validates :name, uniqueness: {scope: :owner_id}
end
