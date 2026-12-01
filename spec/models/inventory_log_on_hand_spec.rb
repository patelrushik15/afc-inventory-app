require "rails_helper"

RSpec.describe InventoryLog, "on-hand updates", type: :model do
  let(:home) { create(:home) }
  let(:milk) { create(:supply_item, name: "Whole milk") }
  let(:oats) { create(:supply_item, name: "Rolled oats") }

  def log(kind:, quantity:, supply_item:, **attributes)
    build(:inventory_log, home: home, supply_item: supply_item, kind: kind, quantity: BigDecimal(quantity.to_s), **attributes)
  end

  it "raises on hand when a received log is saved" do
    stock_level = create(:stock_level, home: home, supply_item: milk, on_hand: BigDecimal(1))

    log(kind: "received", quantity: 2, supply_item: milk).save!

    expect(stock_level.reload.on_hand).to eq(3)
  end

  it "lowers on hand when a used log is saved" do
    stock_level = create(:stock_level, home: home, supply_item: oats, on_hand: BigDecimal(3))

    log(kind: "used", quantity: "1.5", supply_item: oats).save!

    expect(stock_level.reload.on_hand).to eq(BigDecimal("1.5"))
  end

  it "allows using exactly what is on hand" do
    stock_level = create(:stock_level, home: home, supply_item: oats, on_hand: BigDecimal(3))

    log(kind: "used", quantity: 3, supply_item: oats).save!

    expect(stock_level.reload.on_hand).to eq(0)
  end

  it "refuses a used log larger than on hand with an error on quantity" do
    stock_level = create(:stock_level, home: home, supply_item: oats, on_hand: BigDecimal(3))
    record = log(kind: "used", quantity: "3.5", supply_item: oats)

    expect(record.save).to be(false)

    expect(record.errors.details[:quantity]).to include(error: :more_than_on_hand, on_hand: "3")
    expect(record.errors.full_messages).to include("Quantity is more than the 3 on hand")
    expect(record).not_to be_persisted
    expect(stock_level.reload.on_hand).to eq(3)
  end

  it "counts an item with no stock level as 0 on hand" do
    record = log(kind: "used", quantity: 1, supply_item: oats)

    expect(record.save).to be(false)
    expect(record.errors.details[:quantity]).to include(error: :more_than_on_hand, on_hand: "0")
    expect(StockLevel.where(home: home, supply_item: oats)).to be_empty
  end

  it "creates a stock level with default rules when an item with none is received" do
    log(kind: "received", quantity: 2, supply_item: milk).save!

    stock_level = StockLevel.find_by!(home: home, supply_item: milk)
    expect(stock_level).to have_attributes(on_hand: 2, buffer_quantity: 0, pack_size: 1, minimum_order_quantity: nil, expected_weekly_usage: nil)
  end

  it "changes only the log's own home and item" do
    stock_level = create(:stock_level, home: home, supply_item: milk, on_hand: BigDecimal(1))
    other_home_level = create(:stock_level, supply_item: milk, on_hand: BigDecimal(1))
    other_item_level = create(:stock_level, home: home, supply_item: oats, on_hand: BigDecimal(1))

    log(kind: "received", quantity: 2, supply_item: milk).save!

    expect([stock_level, other_home_level, other_item_level].map { |level| level.reload.on_hand }).to eq([3, 1, 1])
  end

  it "applies the difference when an edit changes the quantity" do
    stock_level = create(:stock_level, home: home, supply_item: oats, on_hand: BigDecimal(3))
    record = log(kind: "used", quantity: 1, supply_item: oats)
    record.save!

    record.update!(quantity: BigDecimal("1.5"))

    expect(stock_level.reload.on_hand).to eq(BigDecimal("1.5"))
  end

  it "reverses and reapplies the log when an edit changes its kind" do
    stock_level = create(:stock_level, home: home, supply_item: milk, on_hand: BigDecimal(3))
    record = log(kind: "used", quantity: 1, supply_item: milk)
    record.save!

    record.update!(kind: "received", quantity: BigDecimal(2))

    # 3 - 1 = 2 on hand; reversing the Used 1 gives 3, and Received 2 gives 5.
    expect(stock_level.reload.on_hand).to eq(5)
  end

  it "refuses an edit that would use more than on hand and keeps the stored log" do
    stock_level = create(:stock_level, home: home, supply_item: oats, on_hand: BigDecimal(3))
    record = log(kind: "used", quantity: 1, supply_item: oats)
    record.save!

    expect(record.update(quantity: BigDecimal(5))).to be(false)

    expect(record.errors.details[:quantity]).to include(error: :more_than_on_hand, on_hand: "2")
    expect(record.reload.quantity).to eq(1)
    expect(stock_level.reload.on_hand).to eq(2)
  end

  it "leaves on hand alone when an edit changes neither kind nor quantity" do
    stock_level = create(:stock_level, home: home, supply_item: oats, on_hand: BigDecimal(3))
    record = log(kind: "used", quantity: 1, supply_item: oats)
    record.save!

    record.update!(note: "Breakfast")

    expect(stock_level.reload.on_hand).to eq(2)
  end

  it "gives back a used log's quantity when it is deleted" do
    stock_level = create(:stock_level, home: home, supply_item: oats, on_hand: BigDecimal(3))
    record = log(kind: "used", quantity: "1.5", supply_item: oats)
    record.save!

    record.destroy!

    expect(stock_level.reload.on_hand).to eq(3)
  end

  it "takes back a received log's quantity when it is deleted" do
    stock_level = create(:stock_level, home: home, supply_item: milk, on_hand: BigDecimal(1))
    record = log(kind: "received", quantity: 2, supply_item: milk)
    record.save!

    record.destroy!

    expect(stock_level.reload.on_hand).to eq(1)
  end

  it "refuses to delete a received log whose quantity has since been used" do
    stock_level = create(:stock_level, home: home, supply_item: milk, on_hand: BigDecimal(0))
    received = log(kind: "received", quantity: 2, supply_item: milk)
    received.save!
    log(kind: "used", quantity: "1.5", supply_item: milk).save!

    expect(received.destroy).to be(false)

    expect(received.errors.details[:quantity]).to include(error: :more_than_on_hand, on_hand: "0.5")
    expect(described_class.exists?(received.id)).to be(true)
    expect(stock_level.reload.on_hand).to eq(BigDecimal("0.5"))
  end

  it "leaves on hand alone for a log saved with skip_on_hand_adjustment" do
    stock_level = create(:stock_level, home: home, supply_item: oats, on_hand: BigDecimal(0))

    log(kind: "used", quantity: 1, supply_item: oats, skip_on_hand_adjustment: true).save!

    expect(stock_level.reload.on_hand).to eq(0)
  end
end
