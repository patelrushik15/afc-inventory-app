# Purchases and usage over a date range (by logged_on, inclusive) for a set of homes.
#
# Purchases are Received logs; spend is the sum of their costs (receipts without a cost count as receipts but add
# no spend). Usage is Used logs. `logs` is the InventoryLog relation the person may read.
class SupplyReport
  ItemTotal = Data.define(:supply_item, :home, :quantity, :cost)
  HomeTotal = Data.define(:home, :receipts, :spend)
  StorageTotal = Data.define(:storage_type, :spend)

  attr_reader :homes, :from, :to

  def initialize(logs:, homes:, from:, to:)
    @homes = homes.to_a
    @from = from
    @to = to
    @logs = logs.where(home_id: @homes.map(&:id), logged_on: from..to)
  end

  def spend_total
    @spend_total ||= spend_by_storage_type.sum(BigDecimal(0), &:spend)
  end

  # Spend per storage type, largest first; only types with spend.
  def spend_by_storage_type
    @spend_by_storage_type ||= received.where.not(cost: nil).joins(:supply_item)
      .group(SupplyItem.arel_table[:storage_type]).sum(:cost)
      .map { |storage_type, spend| StorageTotal.new(storage_type:, spend:) }
      .sort_by { |total| [-total.spend, SupplyItem.storage_types.keys.index(total.storage_type)] }
  end

  # Every home in the report, with its receipts count and spend.
  def purchases_by_home
    @purchases_by_home ||= begin
      counts = received.group(:home_id).count
      spends = received.group(:home_id).sum(:cost)
      homes.map { |home| HomeTotal.new(home:, receipts: counts.fetch(home.id, 0), spend: spends.fetch(home.id, BigDecimal(0)) || BigDecimal(0)) }
    end
  end

  def purchases_by_item
    @purchases_by_item ||= item_totals(received, with_cost: true)
  end

  def usage_by_item
    @usage_by_item ||= item_totals(@logs.where(kind: "used"), with_cost: false)
  end

  private

  def received
    @logs.where(kind: "received")
  end

  def item_totals(relation, with_cost:)
    columns = [Arel.sql("SUM(inventory_logs.quantity)")]
    columns << Arel.sql("SUM(inventory_logs.cost)") if with_cost
    rows = relation.group(:supply_item_id, :home_id).pluck(:supply_item_id, :home_id, *columns)
    items = SupplyItem.where(id: rows.map(&:first)).index_by(&:id)
    homes_by_id = homes.index_by(&:id)
    rows.map { |item_id, home_id, quantity, cost| ItemTotal.new(supply_item: items.fetch(item_id), home: homes_by_id.fetch(home_id), quantity:, cost:) }
      .sort_by { |total| [total.home.name, total.supply_item.name] }
  end
end
