# Reports: purchases and usage over a date range by item, storage type, and home with spend, and expected vs
# actual usage for one home and week. Everything is limited to the homes the person owns or belongs to.
class ReportsController < ApplicationController
  WEEK_OPTIONS = 12
  MAX_RANGE = 2.years

  before_action :authenticate
  verify_authorized

  def show
    authorize! current_account, to: :use_app?, with: UserPolicy
    homes = authorized_scope(Home.all, type: :active_record_relation, as: :read, with: HomePolicy).order(:name, :id)
    @homes = homes.to_a
    if params[:home_id].present?
      @home = homes.find(params[:home_id])
      authorize! @home, to: :read?, with: HomePolicy
    end
    load_range
    logs = authorized_scope(InventoryLog.all, type: :active_record_relation, as: :read, with: InventoryLogPolicy)
    @report = SupplyReport.new(logs:, homes: @home ? [@home] : @homes, from: @from, to: @to)

    @usage_home = @home || @homes.first
    return if @usage_home.nil?

    @week_options = (0...WEEK_OPTIONS).map { |weeks_ago| current_week - (weeks_ago * 7) }
    @week = parse_date(params[:week])&.beginning_of_week(:monday) || current_week
    @expected_usage = ExpectedUsageReport.new(home: @usage_home, week_of: @week, query: params[:q])
  end

  private

  def current_week
    Date.current.beginning_of_week(:monday)
  end

  def load_range
    @from = parse_date(params[:from]) || Date.current.beginning_of_month
    @to = parse_date(params[:to]) || Date.current
    @from, @to = @to, @from if @from > @to
    @from = @to - MAX_RANGE if @from < @to - MAX_RANGE
  end

  def parse_date(value)
    Date.iso8601(value.to_s)
  rescue Date::Error
    nil
  end
end
