class RecipePolicy < ApplicationPolicy
  def manage?
    user&.id.present? &&
      record.present? &&
      ((allowed_to?(:own_homes?, user, with: UserPolicy) && record.home_id.nil? && record.created_by_id == user.id) || allowed_to?(:cook?, record.home, with: HomePolicy))
  end

  def read?
    user&.id.present? &&
      record.present? &&
      ((record.home_id.nil? && (record.created_by_id == user.id || allowed_to?(:employ?, record.created_by, with: UserPolicy))) || allowed_to?(:read?, record.home, with: HomePolicy))
  end

  alias_rule :destroy?, to: :manage?

  relation_scope(:manage) do |relation|
    if user&.id.present?
      (allowed_to?(:own_homes?, user, with: UserPolicy) ? relation.where(home_id: nil, created_by_id: user.id) : relation.none)
        .or(relation.where(home_id: authorized_scope(Home.all, as: :cook, with: HomePolicy)))
    else
      relation.none
    end
  end

  relation_scope(:read) do |relation|
    if user&.id.present?
      relation.where(home_id: nil).and(relation.where(created_by_id: user.id).or(relation.where(created_by_id: authorized_scope(User.all, as: :employ, with: UserPolicy))))
        .or(relation.where(home_id: authorized_scope(Home.all, as: :read, with: HomePolicy)))
    else
      relation.none
    end
  end
end
