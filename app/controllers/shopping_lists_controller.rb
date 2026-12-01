class ShoppingListsController < ApplicationController
  PAGE_LIMIT = 24
  LINES_LIMIT = 50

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
    @lines_pagy, @lines = pagy(:offset, authorized_scope(@shopping_list.lines, type: :active_record_relation, as: :read, with: ShoppingListLinePolicy).order(:id).preload({supply_item: {owner: {owned_homes: :memberships}}}), limit: LINES_LIMIT)
    @census = authorized_scope(@shopping_list.home.census_entries, type: :active_record_relation, as: :read, with: CensusEntryPolicy).where(effective_on: ..@shopping_list.week_of).newest_first.first
    @can_generate = @shopping_list.draft? && allowed_to?(:decide?, @shopping_list, with: ShoppingListPolicy)
    new_shopping_list_line = @shopping_list.lines.build
    @can_create_lines = allowed_to?(:manage?, new_shopping_list_line, with: ShoppingListLinePolicy)
  end

  def approve
    @shopping_list = authorized_scope(ShoppingList.all, type: :active_record_relation, as: :read, with: ShoppingListPolicy).preload({home: :memberships}).find(params.expect(:id))
    authorize! @shopping_list, to: :read?, with: ShoppingListPolicy
    authorize! @shopping_list, to: :decide?, with: ShoppingListPolicy
    @shopping_list.approve!
    destination = ShoppingListPolicy.new(@shopping_list, user: current_account).apply(:read?) ? shopping_list_path(@shopping_list) : shopping_lists_path
    redirect_to destination, status: :see_other,
      success: t(".success")
  rescue AASM::InvalidTransition
    destination = ShoppingListPolicy.new(@shopping_list, user: current_account).apply(:read?) ? shopping_list_path(@shopping_list) : shopping_lists_path
    redirect_to destination, alert: t(".refused"), status: :see_other
  rescue ActiveRecord::RecordInvalid => error
    redirect_to shopping_list_path(@shopping_list), alert: error.record.errors.full_messages.to_sentence, status: :see_other
  end

  # Generate and Regenerate: fill a draft list from its week's menu and the census (House Manager or Owner).
  def generate
    @shopping_list = authorized_scope(ShoppingList.all, type: :active_record_relation, as: :read, with: ShoppingListPolicy).preload({home: :memberships}).find(params.expect(:id))
    authorize! @shopping_list, to: :read?, with: ShoppingListPolicy
    authorize! @shopping_list, to: :decide?, with: ShoppingListPolicy
    generation = ShoppingListGeneration.new(@shopping_list)
    if generation.generate
      redirect_to shopping_list_path(@shopping_list), status: :see_other,
        success: t(".success", count: @shopping_list.lines.count)
    else
      redirect_to shopping_list_path(@shopping_list), status: :see_other, alert: generation.errors.full_messages.to_sentence
    end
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
