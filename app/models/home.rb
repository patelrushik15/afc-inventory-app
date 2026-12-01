class Home < ApplicationRecord
  normalizes :name, with: ->(value) { StripAttributes.strip(value, allow_empty: true) }

  attr_readonly :owner_id
  belongs_to :owner, class_name: "User"
  has_many :inventory_logs, dependent: :restrict_with_error
  has_many :shopping_lists, dependent: :restrict_with_error
  has_many :purchase_orders, dependent: :restrict_with_error
  has_many :memberships, dependent: :delete_all
  # Keep before :recipes: each PlannedMeal restricts deleting its main recipe.
  has_many :weekly_menus, dependent: :destroy
  has_many :census_entries, dependent: :delete_all
  has_many :stock_levels, dependent: :delete_all
  has_many :low_stock_levels, -> { low_stock }, class_name: "StockLevel", inverse_of: :home
  has_many :recipes, dependent: :destroy

  validates :name, presence: true
end
