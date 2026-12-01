class SupplyItemsController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate, only: %i[index show edit update destroy]
  before_action :set_supply_item, only: %i[edit update destroy]
  verify_authorized
  skip_verify_authorized only: %i[index]
  verify_authorized_scoped only: %i[index]

  def index
    relation = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy).order(:id).preload({owner: {owned_homes: :memberships}})
    @pagy, @supply_items = pagy(:offset, relation, limit: PAGE_LIMIT)
    @new_supply_item = SupplyItem.new
    @new_supply_item.owner = current_account
  end

  def show
    @supply_item = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy).preload({owner: {owned_homes: :memberships}}).find(params.expect(:id))
    authorize! @supply_item, to: :read?, with: SupplyItemPolicy
  end

  def new
    @supply_item = SupplyItem.new
    @supply_item.owner = current_account
    authorize! @supply_item, to: :manage?, with: SupplyItemPolicy
  end

  def create
    @supply_item = SupplyItem.new(supply_item_params)
    @supply_item.owner = current_account
    authorize! @supply_item, to: :manage?, with: SupplyItemPolicy
    if @supply_item.save
      redirect_to supply_item_path(@supply_item), status: :see_other,
        success: t(".success")
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    authorize! @supply_item, to: :manage?, with: SupplyItemPolicy
  end

  def update
    authorize! @supply_item, to: :manage?, with: SupplyItemPolicy
    if @supply_item.update(supply_item_params)
      redirect_to supply_item_path(@supply_item), status: :see_other,
        success: t(".success")
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    authorize! @supply_item, to: :destroy?, with: SupplyItemPolicy
    @supply_item.destroy!
    redirect_to supply_items_path, status: :see_other,
      success: t(".success", descriptor: @supply_item.name.truncate(60))
  rescue ActiveRecord::RecordNotDestroyed => error
    redirect_to supply_items_path, alert: error.record.errors.full_messages.to_sentence, status: :see_other
  end

  private

  def set_supply_item
    @supply_item = authorized_scope(SupplyItem.all, type: :active_record_relation, as: :manage, with: SupplyItemPolicy).find(params.expect(:id))
  end

  def supply_item_params
    params.expect(supply_item: [:name, :storage_type, :unit, :notes])
  end
end
