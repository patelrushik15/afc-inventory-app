class MenuChangeRequestPolicy < ApplicationPolicy
  def decide?
    user&.id.present? && allowed_to?(:manage?, record&.planned_meal, with: PlannedMealPolicy)
  end

  def read?
    user&.id.present? && allowed_to?(:read?, record&.planned_meal, with: PlannedMealPolicy)
  end

  relation_scope(:decide) do |relation|
    if user&.id.present?
      relation.where(planned_meal_id: authorized_scope(PlannedMeal.all, as: :manage, with: PlannedMealPolicy))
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
