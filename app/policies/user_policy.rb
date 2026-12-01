class UserPolicy < ApplicationPolicy
  def employ?
    user&.id.present? &&
      record&.owned_homes&.any? { |home| home.memberships.any? { |membership| membership.user_id == user.id } }
  end

  def own_homes?
    record&.owned_homes&.any?
  end

  def use_app?
    user&.id.present? && record == user
  end

  relation_scope(:employ) do |relation|
    if user&.id.present?
      homes = Home.where(id: Membership.where(user_id: user.id).select(:home_id))
      relation.where(id: homes.select(:owner_id))
    else
      relation.none
    end
  end

  relation_scope(:use_app) do |relation|
    if user&.id.present?
      relation.where(id: user.id)
    else
      relation.none
    end
  end
end
