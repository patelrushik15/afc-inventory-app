# The Meal Served flow for one planned meal: diners → confirmation → options (Log Usage or Edit) → Edit usage.
# Nothing is saved until Log Usage (create). The steps between carry the entered counts, and on the Edit screen
# the rows, in the query string; POST steps validate or revise and then redirect to the next GET step.
class PlannedMeals::MealServicesController < ApplicationController
  before_action :authenticate
  before_action :set_planned_meal
  verify_authorized
  before_action :authorize_serving
  before_action :refuse_unless_today
  before_action :refuse_when_served
  before_action :build_serving

  def new
    @serving.diners_main = latest_census_count if serving_params[:diners_main].nil?
    @census_count = latest_census_count
  end

  # Diners screen submit: stay with field errors, or go on to the confirmation.
  def check
    if @serving.valid?
      redirect_to confirm_planned_meal_meal_service_path(@planned_meal, meal_serving: diner_counts), status: :see_other
    else
      @census_count = latest_census_count
      render :new, status: :unprocessable_content
    end
  end

  def confirm
    redirect_to_diners unless @serving.valid?
  end

  def options
    return redirect_to_diners unless @serving.valid?

    @rows = @serving.scaled_rows
  end

  def usage
    return redirect_to_diners unless @serving.valid?

    @rows = submitted_rows || @serving.scaled_rows.map { |row| usage_row(row.supply_item, row.quantity) }
    load_add_options
  end

  # Edit screen's Remove and Add buttons: revise the rows and show the Edit screen again.
  def revise_usage
    return redirect_to_diners unless @serving.valid?

    rows = submitted_rows || []
    rows.delete_at(Integer(params[:remove], 10)) if params[:remove].to_s.match?(/\A\d+\z/)
    if params[:add].present? && serving_params[:add_supply_item_id].present?
      rows << usage_row(catalog.find(serving_params[:add_supply_item_id]), serving_params[:add_quantity])
    end
    redirect_to usage_planned_meal_meal_service_path(@planned_meal, meal_serving: diner_counts.merge(edited: 1, rows: rows_param(rows))),
      status: :see_other
  end

  # Log Usage (no rows submitted: the scaled rows) or the Edit screen's Log usage (exactly the submitted rows).
  def create
    unless @serving.valid?
      @census_count = latest_census_count
      return render(:new, status: :unprocessable_content)
    end

    edited_rows = submitted_rows
    rows = edited_rows || @serving.scaled_rows
    if @serving.log(rows)
      redirect_to home_path(@planned_meal.weekly_menu.home), status: :see_other,
        success: t(".success", meal: meal_label)
    elsif @serving.errors.of_kind?(:base, :already_served) || @serving.errors.of_kind?(:base, :not_today)
      redirect_to home_path(@planned_meal.weekly_menu.home), status: :see_other, alert: @serving.errors.full_messages.to_sentence
    elsif edited_rows
      @rows = edited_rows.each_with_index.map { |row, index| row.with(errors: @serving.logs[index].errors.full_messages_for(:quantity) + @serving.logs[index].errors.full_messages_for(:supply_item)) }
      load_add_options
      render :usage, status: :unprocessable_content
    else
      @rows = rows
      @refusal = refusal_message
      render :options, status: :unprocessable_content
    end
  end

  private

  UsageRow = Data.define(:supply_item, :quantity, :errors)

  def set_planned_meal
    @planned_meal = authorized_scope(PlannedMeal.all, type: :active_record_relation, as: :read, with: PlannedMealPolicy)
      .preload(:main_recipe, :alternative_recipe, :meal_service, weekly_menu: {home: :memberships})
      .find(params.expect(:planned_meal_id))
  end

  # Any staff member of the home may mark its meals served and log what they used.
  def authorize_serving
    authorize! @planned_meal, to: :read?, with: PlannedMealPolicy
    # Built apart from @planned_meal so its has_one stays the stored service (or none).
    meal_service = MealService.new(planned_meal_id: @planned_meal.id, served_by: current_account)
    authorize! meal_service, to: :read?, with: MealServicePolicy
  end

  # Meal Served is offered and accepted only for today's meals, at every step.
  def refuse_unless_today
    return if @planned_meal.today?

    redirect_to home_path(@planned_meal.weekly_menu.home), status: :see_other,
      alert: t("planned_meals.meal_services.not_today", meal: meal_label, date: l(@planned_meal.date, format: :full_date))
  end

  def refuse_when_served
    return unless @planned_meal.meal_service&.persisted?

    redirect_to home_path(@planned_meal.weekly_menu.home), status: :see_other,
      alert: t("planned_meals.meal_services.already_served", meal: meal_label)
  end

  def build_serving
    @serving = MealServing.new(planned_meal: @planned_meal, served_by: current_account,
      diners_main: serving_params[:diners_main], diners_alternative: serving_params[:diners_alternative])
    @home = @planned_meal.weekly_menu.home
    @meal_label = meal_label
  end

  def serving_params
    @serving_params ||= params.fetch(:meal_serving, {}).permit(:diners_main, :diners_alternative, :edited, :add_supply_item_id, :add_quantity,
      rows: [:supply_item_id, :quantity])
  end

  def diner_counts
    {diners_main: @serving.diners_main, diners_alternative: @serving.diners_alternative}
  end

  def redirect_to_diners
    redirect_to new_planned_meal_meal_service_path(@planned_meal, meal_serving: diner_counts), status: :see_other
  end

  def latest_census_count
    @home_census_count ||= authorized_scope(@planned_meal.weekly_menu.home.census_entries, type: :active_record_relation, as: :read, with: CensusEntryPolicy)
      .where(effective_on: ..Date.current).newest_first.first&.resident_count
  end

  # Supply items the Edit screen may offer and accept: the home owner's catalog, as this person may read it.
  def catalog
    authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy)
      .where(owner_id: @planned_meal.weekly_menu.home.owner_id)
  end

  # The Edit screen's rows, or nil when the person has not opened Edit (an edited list can be empty).
  def submitted_rows
    return if serving_params[:edited].blank?

    rows = serving_params[:rows] || []

    rows = rows.values if rows.respond_to?(:values) && !rows.is_a?(Array)
    items = catalog.where(id: rows.pluck(:supply_item_id)).index_by(&:id)
    rows.map do |row|
      usage_row(items.fetch(row[:supply_item_id]) { raise ActiveRecord::RecordNotFound }, row[:quantity])
    end
  end

  def usage_row(supply_item, quantity)
    UsageRow.new(supply_item:, quantity:, errors: [])
  end

  def rows_param(rows)
    rows.map { |row| {supply_item_id: row.supply_item.id, quantity: helpers.quantity_text(row.quantity)} }
  end

  def load_add_options
    @add_options = catalog.order(:name, :id).pluck(:name, :id)
    @sources = @serving.scaled_rows.to_h { |row| [row.supply_item.id, row.sources] }
  end

  def refusal_message
    log = @serving.refused_logs.first
    return @serving.errors.full_messages.to_sentence if log.nil?

    problem = log.errors.messages_for(:quantity).presence || log.errors.full_messages
    t("planned_meals.meal_services.create.refused", item: log.supply_item.name, problem: problem.to_sentence)
  end

  def meal_label
    t("planned_meals.meal_services.meal_label",
      day: helpers.enum_label(@planned_meal, :day), meal: helpers.enum_label(@planned_meal, :meal).downcase)
  end
end
