class Membership < ApplicationRecord
  # Forms name each User by exact email, and the controller looks it up.
  attr_accessor :user_email

  enum :role,
    {
      "caregiver" => "caregiver",
      "cook" => "cook",
      "house_manager" => "house_manager"
    },
    validate: true
  validates :role, presence: true

  attr_readonly :home_id, :user_id
  belongs_to :home
  belongs_to :user

  validates :user, uniqueness: {scope: :home_id}
end
