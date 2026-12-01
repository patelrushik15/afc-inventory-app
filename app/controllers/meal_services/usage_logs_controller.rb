class MealServices::UsageLogsController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate
  before_action :set_meal_service
  verify_authorized
  verify_authorized_scoped only: %i[index]

  def index
    authorize! @meal_service, to: :read?, with: MealServicePolicy
    @pagy, @usage_logs = pagy(:offset, authorized_scope(@meal_service.usage_logs, type: :active_record_relation, as: :read, with: InventoryLogPolicy).order(:id).preload({home: :memberships}, {supply_item: {owner: {owned_homes: :memberships}}}), limit: PAGE_LIMIT)
  end

  private

  def set_meal_service
    @meal_service = authorized_scope(MealService.all, type: :active_record_relation, as: :read, with: MealServicePolicy).preload({planned_meal: {weekly_menu: {home: :memberships}}}).find(params.expect(:meal_service_id))
  end
end
