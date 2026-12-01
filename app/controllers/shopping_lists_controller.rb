class ShoppingListsController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate
  verify_authorized
  skip_verify_authorized only: %i[index]
  verify_authorized_scoped only: %i[index show]

  def index
    relation = authorized_scope(ShoppingList.all, type: :active_record_relation, as: :read, with: ShoppingListPolicy).newest_first.preload({home: :memberships})
    @pagy, @shopping_lists = pagy(:offset, relation, limit: PAGE_LIMIT)
  end

  def show
    @shopping_list = authorized_scope(ShoppingList.all, type: :active_record_relation, as: :read, with: ShoppingListPolicy).preload({home: :memberships}, {purchase_order: [{home: :memberships}, :shopping_list]}).find(params.expect(:id))
    authorize! @shopping_list, to: :read?, with: ShoppingListPolicy
    @lines_pagy, @lines = pagy(:countless, authorized_scope(@shopping_list.lines, type: :active_record_relation, as: :read, with: ShoppingListLinePolicy).order(:id).preload({supply_item: {owner: {owned_homes: :memberships}}}), page: 1, limit: 5)
    new_shopping_list_line = @shopping_list.lines.build
    @can_create_lines = allowed_to?(:manage?, new_shopping_list_line, with: ShoppingListLinePolicy)
  end

  def destroy
    @shopping_list = authorized_scope(ShoppingList.all, type: :active_record_relation, as: :decide, with: ShoppingListPolicy).preload({home: :memberships}).find(params.expect(:id))
    authorize! @shopping_list, to: :decide?, with: ShoppingListPolicy
    @shopping_list.destroy!
    redirect_to shopping_lists_path, status: :see_other,
      success: t(".success")
  rescue ActiveRecord::RecordNotDestroyed => error
    redirect_to shopping_lists_path, alert: error.record.errors.full_messages.to_sentence, status: :see_other
  end
end
