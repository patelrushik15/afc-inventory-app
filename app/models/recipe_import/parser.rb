# Reads schema.org Recipe data from a page's JSON-LD (<script type="application/ld+json">): a Recipe object, an array
# of objects, or an @graph, at any depth. Returns a Draft, or nil when the page has no Recipe.
class RecipeImport::Parser
  Draft = Data.define(:name, :servings, :meal_type, :instructions, :ingredient_lines)

  MEAL_TYPES = %w[breakfast lunch dinner snack].freeze

  def self.parse(html)
    new(html).draft
  end

  def initialize(html)
    @document = Nokogiri::HTML5(html.to_s)
  end

  def draft
    recipe = recipe_nodes.first
    return if recipe.nil?

    Draft.new(
      name: text(recipe["name"]).presence,
      servings: servings(recipe["recipeYield"]),
      meal_type: meal_type(recipe["recipeCategory"]),
      instructions: instructions(recipe["recipeInstructions"]).presence,
      ingredient_lines: Array.wrap(recipe["recipeIngredient"].presence || recipe["ingredients"]).map { |line| text(line) }.compact_blank
    )
  end

  private

  def recipe_nodes
    @document.css("script[type='application/ld+json']").flat_map do |script|
      collect(JSON.parse(script.text))
    rescue JSON::ParserError
      []
    end
  end

  def collect(node, depth = 0)
    return [] if depth > 6

    case node
    when Array
      node.flat_map { |child| collect(child, depth + 1) }
    when Hash
      own = recipe?(node) ? [node] : []
      own + collect(node["@graph"], depth + 1) + collect(node["mainEntity"], depth + 1)
    else
      []
    end
  end

  def recipe?(node)
    Array.wrap(node["@type"]).any? { |type| type.to_s.delete_prefix("http://schema.org/").delete_prefix("https://schema.org/") == "Recipe" }
  end

  def servings(value)
    Array.wrap(value).each do |candidate|
      number = candidate.is_a?(Numeric) ? candidate.to_i : candidate.to_s[/\d+/]&.to_i
      return number if number&.positive?
    end
    nil
  end

  def meal_type(value)
    categories = Array.wrap(value).map { |category| text(category).downcase }
    MEAL_TYPES.find { |type| categories.any? { |category| category.include?(type) } } ||
      ("dinner" if categories.any? { |category| category.include?("main") })
  end

  def instructions(value)
    case value
    when Array
      value.map { |step| instructions(step) }.compact_blank.join("\n")
    when Hash
      if value["itemListElement"]
        [text(value["name"]).presence, instructions(value["itemListElement"])].compact_blank.join("\n")
      else
        text(value["text"].presence || value["name"])
      end
    else
      text(value)
    end
  end

  # Plain text from a JSON-LD string: tags dropped, entities decoded, whitespace collapsed.
  def text(value)
    return "" unless value.is_a?(String) || value.is_a?(Numeric)

    Nokogiri::HTML5.fragment(value.to_s).text.squish
  end
end
