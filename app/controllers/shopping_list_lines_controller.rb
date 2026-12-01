class ShoppingListLinesController < ApplicationController
  before_action :authenticate, only: %i[show edit update destroy]
  before_action :set_shopping_list_line, only: %i[edit update destroy edit_supply_item_options]
  verify_authorized

  def show
    @shopping_list_line = authorized_scope(ShoppingListLine.all, type: :active_record_relation, as: :read, with: ShoppingListLinePolicy).preload({shopping_list: {home: :memberships}}, {supply_item: {owner: {owned_homes: :memberships}}}).find(params.expect(:id))
    authorize! @shopping_list_line, to: :read?, with: ShoppingListLinePolicy
  end

  def edit
    authorize! @shopping_list_line, to: :manage?, with: ShoppingListLinePolicy
    load_reference_options
  end

  def update
    authorize! @shopping_list_line, to: :manage?, with: ShoppingListLinePolicy
    @shopping_list_line.supply_item = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy).find(shopping_list_line_params[:supply_item_id]) if shopping_list_line_params[:supply_item_id].present?
    if @shopping_list_line.update(shopping_list_line_params)
      redirect_to shopping_list_path(@shopping_list_line.shopping_list_id), status: :see_other,
        success: t(".success")
    else
      load_reference_options
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    authorize! @shopping_list_line, to: :destroy?, with: ShoppingListLinePolicy
    destination = allowed_to?(:read?, @shopping_list_line.shopping_list, with: ShoppingListPolicy) ? shopping_list_path(@shopping_list_line.shopping_list) : root_path
    @shopping_list_line.destroy!
    redirect_to destination, status: :see_other,
      success: t(".success")
  end

  # Create and update find each submitted ID through this same scope; keep the two in step.
  def edit_supply_item_options
    authorize! @shopping_list_line, to: :manage?, with: ShoppingListLinePolicy
    pattern = "%#{SupplyItem.sanitize_sql_like(params[:q].to_s.delete("\0"))}%"
    supply_items = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy)
      .where(SupplyItem.arel_table[:name].matches(pattern))
      .order(name: :asc, id: :asc).limit(20)
    render json: supply_items.pluck(:name, :id).map { |label, value| {label:, value:} }
  end

  private

  def set_shopping_list_line
    @shopping_list_line = authorized_scope(ShoppingListLine.all, type: :active_record_relation, as: :manage, with: ShoppingListLinePolicy).preload({shopping_list: {home: :memberships}}).find(params.expect(:id))
  end

  def shopping_list_line_params
    params.expect(shopping_list_line: [:supply_item_id, :quantity_needed, :on_hand_at_generation, :packs_to_order, :order_quantity])
  end

  def load_reference_options
    @shopping_list_line_supply_item_id_options = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy)
      .where(id: @shopping_list_line.supply_item_id).pluck(:name, :id)
  end
end
