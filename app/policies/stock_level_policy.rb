class StockLevelPolicy < ApplicationPolicy
  def stock?
    user&.id.present? && allowed_to?(:approve?, record&.home, with: HomePolicy)
  end

  def manage?
    user&.id.present? && allowed_to?(:administer?, record&.home, with: HomePolicy)
  end

  def read?
    user&.id.present? && allowed_to?(:read?, record&.home, with: HomePolicy)
  end

  relation_scope(:stock) do |relation|
    if user&.id.present?
      relation.where(home_id: authorized_scope(Home.all, as: :approve, with: HomePolicy))
    else
      relation.none
    end
  end

  relation_scope(:manage) do |relation|
    if user&.id.present?
      relation.where(home_id: authorized_scope(Home.all, as: :administer, with: HomePolicy))
    else
      relation.none
    end
  end

  relation_scope(:read) do |relation|
    if user&.id.present?
      relation.where(home_id: authorized_scope(Home.all, as: :read, with: HomePolicy))
    else
      relation.none
    end
  end
end
