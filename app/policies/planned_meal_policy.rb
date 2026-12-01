class PlannedMealPolicy < ApplicationPolicy
  def manage?
    user&.id.present? && allowed_to?(:manage?, record&.weekly_menu, with: WeeklyMenuPolicy)
  end

  def read?
    user&.id.present? && allowed_to?(:read?, record&.weekly_menu, with: WeeklyMenuPolicy)
  end

  alias_rule :destroy?, to: :manage?

  relation_scope(:manage) do |relation|
    if user&.id.present?
      relation.where(weekly_menu_id: authorized_scope(WeeklyMenu.all, as: :manage, with: WeeklyMenuPolicy))
    else
      relation.none
    end
  end

  relation_scope(:read) do |relation|
    if user&.id.present?
      relation.where(weekly_menu_id: authorized_scope(WeeklyMenu.all, as: :read, with: WeeklyMenuPolicy))
    else
      relation.none
    end
  end
end
