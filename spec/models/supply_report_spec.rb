require "rails_helper"

RSpec.describe SupplyReport do
  def report(data, homes: [data[:maple], data[:birch]], from: Date.new(2026, 11, 1), to: Date.new(2026, 11, 30))
    described_class.new(logs: InventoryLog.all, homes:, from:, to:)
  end

  it "totals November 2026 spend by storage type and lists usage by item and home" do
    data = november_logs
    result = report(data)

    expect(result.spend_total).to eq(BigDecimal("13.92"))
    expect(result.spend_by_storage_type.map { |total| [total.storage_type, total.spend] }).to eq([["refrigerated", BigDecimal("7.98")], ["pantry", BigDecimal("5.94")]])
    expect(result.usage_by_item.map { |total| [total.home.name, total.supply_item.name, total.quantity] }).to eq([
      ["Birch House", "Dish soap", BigDecimal(1)], ["Maple House", "Frozen ground turkey", BigDecimal(2)], ["Maple House", "Rolled oats", BigDecimal("1.5")]
    ])
    expect(result.purchases_by_home.map { |total| [total.home.name, total.receipts, total.spend] }).to eq([["Maple House", 2, BigDecimal("13.92")], ["Birch House", 0, BigDecimal(0)]])
    expect(result.purchases_by_item.map { |total| [total.supply_item.name, total.quantity, total.cost] }).to eq([["Canned black beans", BigDecimal(6), BigDecimal("5.94")], ["Whole milk", BigDecimal(2), BigDecimal("7.98")]])
  end

  it "covers only the homes given and the dates in range, inclusive" do
    data = november_logs
    expect(report(data, homes: [data[:birch]]).spend_total).to eq(0)
    expect(report(data, from: Date.new(2026, 11, 25), to: Date.new(2026, 11, 25)).spend_total).to eq(BigDecimal("7.98"))
    expect(report(data, from: Date.new(2026, 12, 1), to: Date.new(2026, 12, 31)).spend_total).to eq(BigDecimal("3.99"))
  end

  it "counts a receipt without a cost as a receipt that adds no spend" do
    data = november_logs
    create(:inventory_log, home: data[:birch], supply_item: data[:items][:dish_soap], kind: "received", quantity: 2, logged_on: Date.new(2026, 11, 28), logged_by: data[:owner])

    birch = report(data).purchases_by_home.find { |total| total.home == data[:birch] }
    expect(birch).to have_attributes(receipts: 1, spend: BigDecimal(0))
    expect(report(data).spend_total).to eq(BigDecimal("13.92"))
  end
end
