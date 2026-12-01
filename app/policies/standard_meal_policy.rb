class StandardMealPolicy < ApplicationPolicy
  def manage?
    user&.id.present? && allowed_to?(:manage?, record&.standard_week, with: StandardWeekPolicy)
  end

  def read?
    user&.id.present? && allowed_to?(:read?, record&.standard_week, with: StandardWeekPolicy)
  end

  alias_rule :destroy?, to: :manage?

  relation_scope(:manage) do |relation|
    if user&.id.present?
      relation.where(standard_week_id: authorized_scope(StandardWeek.all, as: :manage, with: StandardWeekPolicy))
    else
      relation.none
    end
  end

  relation_scope(:read) do |relation|
    if user&.id.present?
      relation.where(standard_week_id: authorized_scope(StandardWeek.all, as: :read, with: StandardWeekPolicy))
    else
      relation.none
    end
  end
end
