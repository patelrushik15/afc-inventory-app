class User < ApplicationRecord
  include Rodauth::Rails.model(association_options: {dependent: nil})

  normalizes :name, with: ->(value) { StripAttributes.strip(value, allow_empty: true) }

  has_many :owned_homes, class_name: "Home", foreign_key: "owner_id", dependent: :restrict_with_error
  has_many :memberships, dependent: :delete_all

  validates :name, presence: true
end
