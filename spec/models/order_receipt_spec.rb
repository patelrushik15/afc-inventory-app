require "rails_helper"

RSpec.describe OrderReceipt do
  around do |example|
    travel_to(Time.zone.local(2026, 12, 3, 9)) { example.run }
  end

  def receiver_of(home)
    create(:membership, home:, role: "caregiver", user: create(:user, name: "Marcus Lee")).user
  end

  def row(supply_item, quantity, cost: nil)
    described_class::Row.new(supply_item:, quantity:, cost:)
  end

  describe "Order Received (mode :full)" do
    it "logs only the still-pending dish soap 2 when rice was already received, and marks the order Received" do
      scenario = birch_order(rice_received: 10)
      marcus = receiver_of(scenario.home)
      receipt = described_class.new(scenario.purchase_order, received_by: marcus)

      expect(receipt.remaining_rows.map { |row| [row.supply_item.name, row.quantity] }).to eq([["Dish soap", 2]])
      expect(receipt.log(receipt.remaining_rows)).to be(true)

      log = scenario.purchase_order.receipt_logs.sole
      expect(log).to have_attributes(kind: "received", supply_item: scenario.items[:dish_soap], quantity: 2, logged_by: marcus,
        logged_on: Date.new(2026, 12, 3), home: scenario.home, cost: nil, note: "Order for week of December 7, 2026")
      expect(scenario.stock[:dish_soap].reload.on_hand).to eq(2)
      expect(scenario.lines[:dish_soap].reload.received_quantity).to eq(2)
      expect(scenario.lines[:rice].reload.received_quantity).to eq(10)
      expect(scenario.purchase_order.reload).to have_attributes(status: "received", received_at: Time.zone.local(2026, 12, 3, 9))
    end

    it "logs every line for its remaining amount on a placed order" do
      scenario = birch_order
      receipt = described_class.new(scenario.purchase_order, received_by: scenario.owner)

      expect(receipt.log(receipt.remaining_rows)).to be(true)

      expect(scenario.purchase_order.receipt_logs.count).to eq(2)
      expect(scenario.stock[:rice].reload.on_hand).to eq(15)
      expect(scenario.purchase_order.reload.status).to eq("received")
    end

    it "logs exactly the edited rows: dish soap 1 and paper towels 12 at $9.99, and marks the order Received" do
      scenario = birch_order(rice_received: 10)
      receipt = described_class.new(scenario.purchase_order, received_by: scenario.owner)

      rows = [row(scenario.items[:dish_soap], "1"), row(scenario.items[:paper_towels], "12", cost: "9.99")]
      expect(receipt.log(rows)).to be(true)

      logs = scenario.purchase_order.receipt_logs.preload(:supply_item).to_h { |log| [log.supply_item.name, [log.quantity, log.cost]] }
      expect(logs).to eq("Dish soap" => [1, nil], "Paper towels" => [12, BigDecimal("9.99")])
      expect(scenario.lines[:dish_soap].reload.received_quantity).to eq(1)
      expect(StockLevel.find_by(home: scenario.home, supply_item: scenario.items[:paper_towels])).to have_attributes(on_hand: 12, pack_size: 1)
      expect(scenario.purchase_order.reload.status).to eq("received")
    end

    it "accepts over-delivery on the Edit rows" do
      scenario = birch_order
      receipt = described_class.new(scenario.purchase_order, received_by: scenario.owner)

      receipt.log([row(scenario.items[:rice], "12"), row(scenario.items[:dish_soap], "2")])

      expect(scenario.lines[:rice].reload.received_quantity).to eq(12)
      expect(scenario.stock[:rice].reload.on_hand).to eq(17)
    end

    it "refuses everything when a row is invalid and reports it on that row's log" do
      scenario = birch_order
      receipt = described_class.new(scenario.purchase_order, received_by: scenario.owner)

      result = nil
      expect {
        result = receipt.log([row(scenario.items[:dish_soap], "2"), row(scenario.items[:rice], "-1"), row(scenario.items[:paper_towels], "1", cost: "abc")])
      }.not_to change(InventoryLog, :count)

      expect(result).to be(false)
      expect(receipt.logs[1].errors.full_messages_for(:quantity)).to eq(["Quantity must be greater than 0"])
      expect(receipt.logs[2].errors.full_messages_for(:cost)).to eq(["Cost is not a number"])
      expect(scenario.stock[:dish_soap].reload.on_hand).to eq(0)
      expect(scenario.lines[:dish_soap].reload.received_quantity).to eq(0)
      expect(scenario.purchase_order.reload.status).to eq("placed")
    end

    it "refuses a received order and a cancelled order" do
      scenario = birch_order
      scenario.purchase_order.receive!
      receipt = described_class.new(scenario.purchase_order, received_by: scenario.owner)

      expect { expect(receipt.log(receipt.remaining_rows)).to be(false) }.not_to change(InventoryLog, :count)
      expect(receipt.errors.full_messages).to eq(["This order can no longer be received."])

      other = birch_order
      other.purchase_order.cancel_with_reason("Closed")
      expect(described_class.new(other.purchase_order, received_by: other.owner).log([])).to be(false)
    end

    it "refuses a pending order" do
      scenario = birch_order
      pending_order = create(:purchase_order, home: scenario.home)
      receipt = described_class.new(pending_order, received_by: scenario.owner)

      expect(receipt.log([])).to be(false)
      expect(pending_order.reload.status).to eq("pending")
    end

    it "decides from the stored state, so an order received meanwhile is not received twice" do
      scenario = birch_order
      stale = PurchaseOrder.find(scenario.purchase_order.id)
      described_class.new(scenario.purchase_order, received_by: scenario.owner).then { |receipt| receipt.log(receipt.remaining_rows) }

      receipt = described_class.new(stale, received_by: scenario.owner)
      expect { expect(receipt.log([row(scenario.items[:dish_soap], "2")])).to be(false) }.not_to change(InventoryLog, :count)
    end
  end

  describe "Split Receipt (mode :split)" do
    it "logs rice 10 only, raising on hand 5 → 15, and leaves the order Partially received" do
      scenario = birch_order
      receipt = described_class.new(scenario.purchase_order, received_by: scenario.owner)

      expect(receipt.log([row(scenario.items[:rice], "10")], mode: :split)).to be(true)

      expect(scenario.stock[:rice].reload.on_hand).to eq(15)
      expect(scenario.lines[:rice].reload.received_quantity).to eq(10)
      expect(scenario.lines[:dish_soap].reload.received_quantity).to eq(0)
      expect(scenario.purchase_order.reload.status).to eq("partially_received")
    end

    it "stays Partially received with 1 bottle pending, then Order Received logs the last 1" do
      scenario = birch_order(rice_received: 10)

      described_class.new(scenario.purchase_order, received_by: scenario.owner).log([row(scenario.items[:dish_soap], "1")], mode: :split)
      expect(scenario.purchase_order.reload.status).to eq("partially_received")
      receipt = described_class.new(scenario.purchase_order, received_by: scenario.owner)
      expect(receipt.remaining_rows.map { |row| [row.supply_item.name, row.quantity] }).to eq([["Dish soap", 1]])

      receipt.log(receipt.remaining_rows)

      expect(scenario.purchase_order.receipt_logs.where(supply_item: scenario.items[:dish_soap]).pluck(:quantity)).to contain_exactly(1, 1)
      expect(scenario.purchase_order.reload.status).to eq("received")
    end

    it "marks the order Received when the checked rows leave nothing pending" do
      scenario = birch_order(rice_received: 10)

      described_class.new(scenario.purchase_order, received_by: scenario.owner).log([row(scenario.items[:dish_soap], "2", cost: "3.50")], mode: :split)

      expect(scenario.purchase_order.reload.status).to eq("received")
      expect(scenario.purchase_order.receipt_logs.sole.cost).to eq(BigDecimal("3.5"))
    end

    it "accepts 12 rice for 10 ordered: logs 12, on hand 5 → 17, and the line counts as received" do
      scenario = birch_order

      described_class.new(scenario.purchase_order, received_by: scenario.owner).log([row(scenario.items[:rice], "12")], mode: :split)

      line = scenario.lines[:rice].reload
      expect(line.received_quantity).to eq(12)
      expect(described_class.pending?(line)).to be(false)
      expect(scenario.stock[:rice].reload.on_hand).to eq(17)
      expect(described_class.new(scenario.purchase_order.reload, received_by: scenario.owner).pending_lines).to eq([scenario.lines[:dish_soap]])
    end

    it "needs at least one checked item" do
      scenario = birch_order
      receipt = described_class.new(scenario.purchase_order, received_by: scenario.owner)

      expect(receipt.log([], mode: :split)).to be(false)
      expect(receipt.errors.full_messages).to eq(["Check at least one item"])
      expect(scenario.purchase_order.reload.status).to eq("placed")
    end
  end
end
