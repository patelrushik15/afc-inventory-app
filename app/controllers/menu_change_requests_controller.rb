class MenuChangeRequestsController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate
  verify_authorized
  skip_verify_authorized only: %i[index]
  verify_authorized_scoped only: %i[index]

  def index
    relation = authorized_scope(MenuChangeRequest.all, type: :active_record_relation, as: :read, with: MenuChangeRequestPolicy).awaiting_decision.order(:id).preload({planned_meal: [:main_recipe, {weekly_menu: {home: :memberships}}]}, :requested_by)
    @pagy, @menu_change_requests = pagy(:offset, relation, limit: PAGE_LIMIT)
  end

  def show
    @menu_change_request = authorized_scope(MenuChangeRequest.all, type: :active_record_relation, as: :read, with: MenuChangeRequestPolicy).preload({planned_meal: [:main_recipe, {weekly_menu: {home: :memberships}}]}, {proposed_alternative_recipe: [{created_by: {owned_homes: :memberships}}, {home: :memberships}]}, {proposed_main_recipe: [{created_by: {owned_homes: :memberships}}, {home: :memberships}]}, :requested_by).find(params.expect(:id))
    authorize! @menu_change_request, to: :read?, with: MenuChangeRequestPolicy
  end

  def approve
    @menu_change_request = authorized_scope(MenuChangeRequest.all, type: :active_record_relation, as: :read, with: MenuChangeRequestPolicy).preload({planned_meal: {weekly_menu: {home: :memberships}}}).find(params.expect(:id))
    authorize! @menu_change_request, to: :read?, with: MenuChangeRequestPolicy
    authorize! @menu_change_request, to: :decide?, with: MenuChangeRequestPolicy
    @menu_change_request.approve!
    destination = MenuChangeRequestPolicy.new(@menu_change_request, user: current_account).apply(:read?) ? menu_change_request_path(@menu_change_request) : menu_change_requests_path
    redirect_to destination, status: :see_other,
      success: t(".success")
  rescue AASM::InvalidTransition
    destination = MenuChangeRequestPolicy.new(@menu_change_request, user: current_account).apply(:read?) ? menu_change_request_path(@menu_change_request) : menu_change_requests_path
    redirect_to destination, alert: t(".refused"), status: :see_other
  rescue ActiveRecord::RecordInvalid => error
    redirect_to menu_change_request_path(@menu_change_request), alert: error.record.errors.full_messages.to_sentence, status: :see_other
  end

  def reject
    @menu_change_request = authorized_scope(MenuChangeRequest.all, type: :active_record_relation, as: :read, with: MenuChangeRequestPolicy).preload({planned_meal: {weekly_menu: {home: :memberships}}}).find(params.expect(:id))
    authorize! @menu_change_request, to: :read?, with: MenuChangeRequestPolicy
    authorize! @menu_change_request, to: :decide?, with: MenuChangeRequestPolicy
    @menu_change_request.reject!
    destination = MenuChangeRequestPolicy.new(@menu_change_request, user: current_account).apply(:read?) ? menu_change_request_path(@menu_change_request) : menu_change_requests_path
    redirect_to destination, status: :see_other,
      success: t(".success")
  rescue AASM::InvalidTransition
    destination = MenuChangeRequestPolicy.new(@menu_change_request, user: current_account).apply(:read?) ? menu_change_request_path(@menu_change_request) : menu_change_requests_path
    redirect_to destination, alert: t(".refused"), status: :see_other
  rescue ActiveRecord::RecordInvalid => error
    redirect_to menu_change_request_path(@menu_change_request), alert: error.record.errors.full_messages.to_sentence, status: :see_other
  end
end
