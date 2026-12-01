class RecipeIngredientPolicy < ApplicationPolicy
  def manage?
    user&.id.present? && allowed_to?(:manage?, record&.recipe, with: RecipePolicy)
  end

  def read?
    user&.id.present? && allowed_to?(:read?, record&.recipe, with: RecipePolicy)
  end

  alias_rule :destroy?, to: :manage?

  relation_scope(:manage) do |relation|
    if user&.id.present?
      relation.where(recipe_id: authorized_scope(Recipe.all, as: :manage, with: RecipePolicy))
    else
      relation.none
    end
  end

  relation_scope(:read) do |relation|
    if user&.id.present?
      relation.where(recipe_id: authorized_scope(Recipe.all, as: :read, with: RecipePolicy))
    else
      relation.none
    end
  end
end
