class MealServicesController < ApplicationController
  before_action :authenticate
  before_action :set_meal_service, only: %i[edit update destroy]
  verify_authorized
  verify_authorized_scoped only: %i[show]

  def show
    @meal_service = authorized_scope(MealService.all, type: :active_record_relation, as: :read, with: MealServicePolicy).preload({planned_meal: [:main_recipe, {weekly_menu: {home: :memberships}}]}, :served_by).find(params.expect(:id))
    authorize! @meal_service, to: :read?, with: MealServicePolicy
    @usage_logs_pagy, @usage_logs = pagy(:countless, authorized_scope(@meal_service.usage_logs, type: :active_record_relation, as: :read, with: InventoryLogPolicy).order(:id).preload({home: :memberships}, {supply_item: {owner: {owned_homes: :memberships}}}), page: 1, limit: 5)
  end

  def edit
    authorize! @meal_service, to: :manage?, with: MealServicePolicy
  end

  def update
    authorize! @meal_service, to: :manage?, with: MealServicePolicy
    if @meal_service.update(meal_service_params)
      redirect_to meal_service_path(@meal_service), status: :see_other,
        success: t(".success")
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    authorize! @meal_service, to: :destroy?, with: MealServicePolicy
    @meal_service.destroy!
    redirect_to root_path, status: :see_other,
      success: t(".success")
  rescue ActiveRecord::RecordNotDestroyed => error
    redirect_to root_path, alert: error.record.errors.full_messages.to_sentence, status: :see_other
  end

  private

  def set_meal_service
    @meal_service = authorized_scope(MealService.all, type: :active_record_relation, as: :manage, with: MealServicePolicy).preload({planned_meal: {weekly_menu: :home}}).find(params.expect(:id))
  end

  def meal_service_params
    params.expect(meal_service: [:diners_main, :diners_alternative, :note])
  end
end
