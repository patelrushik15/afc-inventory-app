class ShoppingListLinePolicy < ApplicationPolicy
  def manage?
    user&.id.present? && allowed_to?(:decide?, record&.shopping_list, with: ShoppingListPolicy)
  end

  def read?
    user&.id.present? && allowed_to?(:read?, record&.shopping_list, with: ShoppingListPolicy)
  end

  alias_rule :destroy?, to: :manage?

  relation_scope(:manage) do |relation|
    if user&.id.present?
      relation.where(shopping_list_id: authorized_scope(ShoppingList.all, as: :decide, with: ShoppingListPolicy))
    else
      relation.none
    end
  end

  relation_scope(:read) do |relation|
    if user&.id.present?
      relation.where(shopping_list_id: authorized_scope(ShoppingList.all, as: :read, with: ShoppingListPolicy))
    else
      relation.none
    end
  end
end
