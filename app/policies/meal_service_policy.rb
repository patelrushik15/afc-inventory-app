class MealServicePolicy < ApplicationPolicy
  def manage?
    user&.id.present? && record&.planned_meal&.weekly_menu&.home&.owner_id == user.id
  end

  def read?
    user&.id.present? && allowed_to?(:read?, record&.planned_meal, with: PlannedMealPolicy)
  end

  alias_rule :destroy?, to: :manage?

  relation_scope(:manage) do |relation|
    if user&.id.present?
      weekly_menus = WeeklyMenu.where(home_id: Home.where(owner_id: user.id))
      relation.where(planned_meal_id: PlannedMeal.where(weekly_menu_id: weekly_menus))
    else
      relation.none
    end
  end

  relation_scope(:read) do |relation|
    if user&.id.present?
      relation.where(planned_meal_id: authorized_scope(PlannedMeal.all, as: :read, with: PlannedMealPolicy))
    else
      relation.none
    end
  end
end
