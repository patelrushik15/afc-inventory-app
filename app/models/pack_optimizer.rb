# Turns each supply item's need for a week into whole packs to order. Pure Ruby: it reads no records.
#
# For one item: shortfall = need + buffer − on hand. When the shortfall is above 0, the item is ordered in the
# fewest whole packs whose total (packs × pack size) covers the shortfall and is at least the minimum order
# quantity; order quantity = packs × pack size. Items with no rules use on hand 0, buffer 0, pack size 1, and
# no minimum. Needs for the same item from several recipes are added together first (see .consolidate).
class PackOptimizer
  Rules = Data.define(:on_hand, :buffer, :pack_size, :minimum_order) do
    def initialize(on_hand: 0, buffer: 0, pack_size: 1, minimum_order: nil)
      super(on_hand: BigDecimal(on_hand.to_s), buffer: BigDecimal(buffer.to_s), pack_size: BigDecimal(pack_size.to_s),
            minimum_order: minimum_order.nil? ? nil : BigDecimal(minimum_order.to_s))
    end
  end

  Line = Data.define(:key, :need, :on_hand, :shortfall, :packs, :order_quantity)

  DEFAULT_RULES = Rules.new

  # Adds up [key, quantity] pairs by key, keeping the order in which each key first appears.
  def self.consolidate(requirements)
    requirements.each_with_object({}) do |(key, quantity), totals|
      totals[key] = (totals[key] || BigDecimal(0)) + BigDecimal(quantity.to_s)
    end
  end

  # rules: {key => Rules}; a key without rules uses DEFAULT_RULES.
  def initialize(rules = {})
    @rules = rules
  end

  # needs: {key => need}. Returns one Line per key whose shortfall is above 0, in the order given.
  def call(needs)
    needs.filter_map { |key, need| line_for(key, need) }
  end

  def line_for(key, need)
    rules = @rules.fetch(key, DEFAULT_RULES)
    raise ArgumentError, "pack size must be greater than 0" unless rules.pack_size.positive?

    need = BigDecimal(need.to_s)
    shortfall = need + rules.buffer - rules.on_hand
    return unless shortfall.positive?

    packs = (shortfall / rules.pack_size).ceil
    packs = [packs, (rules.minimum_order / rules.pack_size).ceil].max if rules.minimum_order&.positive?
    Line.new(key:, need:, on_hand: rules.on_hand, shortfall:, packs:, order_quantity: rules.pack_size * packs)
  end
end
