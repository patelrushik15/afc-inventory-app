class StandardWeekPolicy < ApplicationPolicy
  def manage?
    user&.id.present? &&
      allowed_to?(:own_homes?, user, with: UserPolicy) &&
      record.present? &&
      record.owner_id == user.id
  end

  def read?
    user&.id.present? &&
      (record&.owner_id == user.id || allowed_to?(:employ?, record&.owner, with: UserPolicy))
  end

  alias_rule :destroy?, to: :manage?

  relation_scope(:manage) do |relation|
    if user&.id.present? && allowed_to?(:own_homes?, user, with: UserPolicy)
      relation.where(owner_id: user.id)
    else
      relation.none
    end
  end

  relation_scope(:read) do |relation|
    if user&.id.present?
      relation.where(owner_id: user.id)
        .or(relation.where(owner_id: authorized_scope(User.all, as: :employ, with: UserPolicy)))
    else
      relation.none
    end
  end
end
