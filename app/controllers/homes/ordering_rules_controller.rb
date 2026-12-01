# Ordering rules: one editable table of a home's stock levels (buffer, pack size, minimum order, expected weekly
# usage). Only the Owner changes these, through the stock level's own update rule (StockLevelPolicy#manage?).
# Saving updates every row in one transaction; any invalid row keeps the table open with its errors and saves none.
class Homes::OrderingRulesController < ApplicationController
  RULE_FIELDS = %i[buffer_quantity pack_size minimum_order_quantity expected_weekly_usage].freeze
  PAGE_LIMIT = 100

  before_action :authenticate
  before_action :set_home
  verify_authorized
  before_action :load_stock_levels

  def show
  end

  def update
    submitted = params.fetch(:stock_levels, {})
    @stock_levels.each do |stock_level|
      values = submitted[stock_level.id]
      next if values.blank?

      stock_level.assign_attributes(values.permit(*RULE_FIELDS).to_h.transform_values(&:presence))
    end

    saved = false
    StockLevel.transaction do
      raise ActiveRecord::Rollback unless @stock_levels.map(&:valid?).all?

      @stock_levels.each { |stock_level| stock_level.save! if stock_level.changed? }
      saved = true
    end

    if saved
      redirect_to home_ordering_rules_path(@home), status: :see_other, success: t(".success")
    else
      render :show, status: :unprocessable_content
    end
  end

  private

  def set_home
    @home = authorized_scope(Home.all, type: :active_record_relation, as: :read, with: HomePolicy).preload(:memberships).find(params.expect(:home_id))
  end

  def load_stock_levels
    authorize! @home, to: :read?, with: HomePolicy
    authorize! StockLevel.new(home: @home), to: :manage?, with: StockLevelPolicy
    relation = authorized_scope(@home.stock_levels, type: :active_record_relation, as: :manage, with: StockLevelPolicy)
      .joins(:supply_item)
      .merge(SupplyItem.in_order_of(:storage_type, SupplyItem.storage_types.keys))
      .order(SupplyItem.arel_table[:name], :id)
      .preload(:supply_item)
    @pagy, @stock_levels = pagy(:offset, relation, limit: PAGE_LIMIT)
    @stock_levels = @stock_levels.to_a
  end
end
