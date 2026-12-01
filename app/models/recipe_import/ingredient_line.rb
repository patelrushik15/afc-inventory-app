# Splits an ingredient line such as "2 lb ground turkey" or "1 1/2 cups milk" into a quantity, a unit, and the rest,
# and matches the rest to a supply item by name.
class RecipeImport::IngredientLine
  FRACTIONS = {"½" => "1/2", "⅓" => "1/3", "⅔" => "2/3", "¼" => "1/4", "¾" => "3/4", "⅛" => "1/8"}.freeze
  UNITS = {
    "lb" => %w[lb lbs pound pounds], "oz" => %w[oz ounce ounces], "cup" => %w[cup cups c], "tbsp" => %w[tbsp tablespoon tablespoons tbs],
    "tsp" => %w[tsp teaspoon teaspoons], "can" => %w[can cans], "bag" => %w[bag bags], "gallon" => %w[gallon gallons gal],
    "dozen" => %w[dozen], "clove" => %w[clove cloves], "g" => %w[g gram grams], "kg" => %w[kg kilogram kilograms],
    "ml" => %w[ml milliliter milliliters], "l" => %w[l liter liters], "package" => %w[package packages pkg],
    "box" => %w[box boxes], "bottle" => %w[bottle bottles], "jar" => %w[jar jars], "pinch" => %w[pinch pinches],
    "slice" => %w[slice slices], "quart" => %w[quart quarts qt], "pint" => %w[pint pints]
  }.flat_map { |unit, spellings| spellings.map { |spelling| [spelling, unit] } }.to_h.freeze
  IGNORED_WORDS = %w[of and or a an the to for fresh large small medium about chopped diced shredded sliced minced optional].freeze

  attr_reader :text, :quantity, :unit, :name

  def initialize(text)
    @text = text.to_s.squish
    parse
  end

  # The supply item whose last word (its head noun, as in "Frozen ground *turkey*") appears in this line, preferring
  # the one sharing the most words with it, then the shortest name; nil when none does.
  def match(supply_items)
    line_words = words(name.presence || text)
    candidates = supply_items.filter_map do |item|
      item_words = words(item.name)
      next if item_words.empty? || !line_words.include?(item_words.last)

      [-(item_words & line_words).size, item.name.length, item]
    end
    candidates.min_by { |overlap, length, _item| [overlap, length] }&.last
  end

  private

  def parse
    rest = FRACTIONS.reduce(text) { |line, (glyph, fraction)| line.gsub(glyph, " #{fraction}") }.squish
    if (number = rest.match(/\A(\d+\s+\d+\/\d+|\d+\/\d+|\d+(?:\.\d+)?)(?:\s*(?:-|to)\s*\d+(?:\.\d+)?)?\s*/))
      @quantity = number[1].split.sum { |part| Rational(part) }.then { |value| BigDecimal(value, 6).round(2) }
      rest = number.post_match
    end
    first, remainder = rest.split(/\s+/, 2)
    if first && (unit = UNITS[first.downcase.delete(".")])
      @unit = unit
      rest = remainder.to_s
    end
    @name = rest.sub(/\Aof\s+/i, "").squish
  end

  def words(value)
    value.downcase.scan(/[a-z]+/).map(&:singularize) - IGNORED_WORDS
  end
end
