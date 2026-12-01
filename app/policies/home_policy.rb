class HomePolicy < ApplicationPolicy
  def administer?
    user&.id.present? && record&.owner_id == user.id
  end

  def approve?
    user&.id.present? &&
      (record&.owner_id == user.id || record&.memberships&.any? { |membership| membership.user_id == user.id && membership.role == "house_manager" })
  end

  def cook?
    user&.id.present? &&
      (record&.owner_id == user.id || record&.memberships&.any? { |membership| membership.user_id == user.id && %w[cook house_manager].include?(membership.role) })
  end

  def read?
    user&.id.present? &&
      (record&.owner_id == user.id || record&.memberships&.any? { |membership| membership.user_id == user.id })
  end

  relation_scope(:administer) do |relation|
    if user&.id.present?
      relation.where(owner_id: user.id)
    else
      relation.none
    end
  end

  relation_scope(:approve) do |relation|
    if user&.id.present?
      relation.where(owner_id: user.id)
        .or(relation.where(id: Membership.where(user_id: user.id, role: "house_manager").select(:home_id)))
    else
      relation.none
    end
  end

  relation_scope(:cook) do |relation|
    if user&.id.present?
      relation.where(owner_id: user.id)
        .or(relation.where(id: Membership.where(user_id: user.id, role: %w[cook house_manager]).select(:home_id)))
    else
      relation.none
    end
  end

  relation_scope(:read) do |relation|
    if user&.id.present?
      relation.where(owner_id: user.id)
        .or(relation.where(id: Membership.where(user_id: user.id).select(:home_id)))
    else
      relation.none
    end
  end
end
