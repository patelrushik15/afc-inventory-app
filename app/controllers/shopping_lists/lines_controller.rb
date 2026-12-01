class ShoppingLists::LinesController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate, only: %i[index new create]
  before_action :set_shopping_list
  verify_authorized
  verify_authorized_scoped only: %i[index]

  def index
    authorize! @shopping_list, to: :read?, with: ShoppingListPolicy
    @pagy, @lines = pagy(:offset, authorized_scope(@shopping_list.lines, type: :active_record_relation, as: :read, with: ShoppingListLinePolicy).order(:id).preload({supply_item: {owner: {owned_homes: :memberships}}}), limit: PAGE_LIMIT)
    new_shopping_list_line = @shopping_list.lines.build
    @can_create_lines = allowed_to?(:manage?, new_shopping_list_line, with: ShoppingListLinePolicy)
  end

  def new
    authorize! @shopping_list, to: :read?, with: ShoppingListPolicy
    @shopping_list_line = @shopping_list.lines.build
    authorize! @shopping_list_line, to: :manage?, with: ShoppingListLinePolicy
    load_reference_options
  end

  def create
    authorize! @shopping_list, to: :read?, with: ShoppingListPolicy
    @shopping_list_line = @shopping_list.lines.build(shopping_list_line_params)
    authorize! @shopping_list_line, to: :manage?, with: ShoppingListLinePolicy
    @shopping_list_line.supply_item = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy).find(shopping_list_line_params[:supply_item_id]) if shopping_list_line_params[:supply_item_id].present?
    if @shopping_list_line.save
      redirect_to shopping_list_path(@shopping_list), status: :see_other,
        success: t(".success")
    else
      load_reference_options
      render :new, status: :unprocessable_content
    end
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def new_supply_item_options
    authorize! @shopping_list, to: :read?, with: ShoppingListPolicy
    @shopping_list_line = @shopping_list.lines.build
    authorize! @shopping_list_line, to: :manage?, with: ShoppingListLinePolicy
    pattern = "%#{SupplyItem.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    supply_items = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy)
      .where(SupplyItem.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: supply_items.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  private

  def set_shopping_list
    @shopping_list = authorized_scope(ShoppingList.all, type: :active_record_relation, as: :read, with: ShoppingListPolicy).preload({home: :memberships}).find(params.expect(:shopping_list_id))
  end

  def shopping_list_line_params
    params.expect(shopping_list_line: [:supply_item_id, :quantity_needed, :on_hand_at_generation, :packs_to_order, :order_quantity])
  end

  def load_reference_options
    @shopping_list_line_supply_item_id_options = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy)
      .where(id: @shopping_list_line.supply_item_id).pluck(:name, :id)
  end
end
