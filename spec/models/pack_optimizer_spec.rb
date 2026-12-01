require "rails_helper"

RSpec.describe PackOptimizer do
  def rules(**attributes)
    PackOptimizer::Rules.new(**attributes)
  end

  def line(need, **attributes)
    described_class.new(item: rules(**attributes)).line_for(:item, need)
  end

  describe "#line_for" do
    it "orders frozen ground turkey in 2 packs to reach the minimum order" do
      result = line(1, on_hand: 1, buffer: 2, pack_size: 1, minimum_order: 2)

      expect(result).to have_attributes(need: 1, on_hand: 1, shortfall: 2, packs: 2, order_quantity: 2)
    end

    it "orders whole milk in 1 pack" do
      result = line(BigDecimal("0.6"), on_hand: 1, buffer: 1, pack_size: 1)

      expect(result).to have_attributes(shortfall: BigDecimal("0.6"), packs: 1, order_quantity: 1)
    end

    it "orders frozen mixed vegetables in 1 pack of 2 lb for a 0.25 lb shortfall" do
      result = line(BigDecimal("1.25"), on_hand: 2, buffer: 1, pack_size: 2)

      expect(result).to have_attributes(shortfall: BigDecimal("0.25"), packs: 1, order_quantity: 2)
    end

    it "orders nothing for large eggs when the shortfall is exactly 0" do
      expect(line(1, on_hand: 2, buffer: 1, pack_size: 1)).to be_nil
    end

    it "orders nothing when on hand already covers need and buffer" do
      expect(line(1, on_hand: 10, buffer: 3, pack_size: 6, minimum_order: 6)).to be_nil
    end

    it "orders nothing for a zero need with no buffer" do
      expect(line(0)).to be_nil
    end

    it "orders laundry detergent from its expected weekly usage" do
      expect(line(BigDecimal("0.5"), on_hand: 1, buffer: 1, pack_size: 1)).to have_attributes(packs: 1, order_quantity: 1)
    end

    it "orders paper towels in one pack of 12 for a shortfall of 4" do
      expect(line(6, on_hand: 8, buffer: 6, pack_size: 12)).to have_attributes(shortfall: 4, packs: 1, order_quantity: 12)
    end

    it "uses the fewest packs that cover the shortfall exactly at a pack boundary" do
      expect(line(10, pack_size: 5)).to have_attributes(packs: 2, order_quantity: 10)
      expect(line(BigDecimal("10.01"), pack_size: 5)).to have_attributes(packs: 3, order_quantity: 15)
    end

    it "rounds a minimum order that is not a whole number of packs up to whole packs" do
      expect(line(1, pack_size: 6, minimum_order: 8)).to have_attributes(packs: 2, order_quantity: 12)
    end

    it "ignores a minimum below what the shortfall already needs" do
      expect(line(9, pack_size: 2, minimum_order: 2)).to have_attributes(packs: 5, order_quantity: 10)
    end

    it "ignores a zero minimum" do
      expect(line(1, pack_size: 1, minimum_order: 0)).to have_attributes(packs: 1, order_quantity: 1)
    end

    it "works with fractional pack sizes" do
      expect(line(1, pack_size: BigDecimal("0.5"))).to have_attributes(packs: 2, order_quantity: 1)
    end

    it "uses on hand 0, buffer 0, pack size 1, and no minimum for an item without rules" do
      result = described_class.new.line_for(:unknown, BigDecimal("2.3"))

      expect(result).to have_attributes(on_hand: 0, shortfall: BigDecimal("2.3"), packs: 3, order_quantity: 3)
    end

    it "refuses a pack size of 0" do
      expect { line(1, pack_size: 0) }.to raise_error(ArgumentError, /pack size/)
    end
  end

  describe ".consolidate" do
    it "adds up each item's needs across recipes in first-seen order" do
      totals = described_class.consolidate([[:milk, BigDecimal("0.4167")], [:turkey, 1], [:milk, BigDecimal("0.1875")]])

      expect(totals).to eq(milk: BigDecimal("0.6042"), turkey: 1)
      expect(totals.keys).to eq(%i[milk turkey])
    end

    it "returns nothing for no requirements" do
      expect(described_class.consolidate([])).to eq({})
    end
  end

  describe "#call" do
    it "returns a line per item that needs ordering, skipping covered items, in the order given" do
      optimizer = described_class.new(
        turkey: rules(on_hand: 1, buffer: 2, pack_size: 1, minimum_order: 2),
        eggs: rules(on_hand: 2, buffer: 1, pack_size: 1),
        vegetables: rules(on_hand: 2, buffer: 1, pack_size: 2)
      )

      lines = optimizer.call(turkey: 1, eggs: 1, vegetables: BigDecimal("1.25"))

      expect(lines.map { |result| [result.key, result.packs, result.order_quantity] }).to eq([[:turkey, 2, 2], [:vegetables, 1, 2]])
    end
  end
end
