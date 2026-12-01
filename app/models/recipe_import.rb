# The Review imported recipe form: everything read from a link, editable, and saved only by #save, which creates one
# Recipe (with the link as source_url, a home version when `home` is set) and its ingredients in one transaction.
# Each ingredient row must name a supply item from `catalog` (the home owner's, or the Owner's own, catalog).
class RecipeImport
  include ActiveModel::Model
  include ActiveModel::Attributes

  Row = Struct.new(:source_text, :quantity, :unit, :supply_item_id, :errors) do
    def matched?
      supply_item_id.present?
    end
  end

  attribute :name, :string
  attribute :servings, :string
  attribute :meal_type, :string
  attribute :instructions, :string
  attribute :source_url, :string

  attr_accessor :home, :created_by, :catalog
  attr_reader :rows, :recipe

  def self.human_attribute_name(attribute, options = {})
    Recipe.human_attribute_name(attribute, options)
  end

  def self.from_draft(draft, source_url:, catalog:, home:, created_by:)
    items = catalog.to_a
    rows = draft.ingredient_lines.map do |text|
      line = IngredientLine.new(text)
      item = line.match(items)
      {source_text: text, quantity: line.quantity, unit: line.unit.presence || item&.unit, supply_item_id: item&.id}
    end
    new(name: draft.name, servings: draft.servings, meal_type: draft.meal_type, instructions: draft.instructions,
      source_url:, catalog:, home:, created_by:, rows:)
  end

  def initialize(rows: [], **attributes)
    super(**attributes)
    @rows = rows.map { |row| build_row(row) }
  end

  def remove_row(index)
    rows.delete_at(index) if index.between?(0, rows.size - 1)
  end

  def add_row(supply_item_id:, quantity:)
    item = catalog.find(supply_item_id)
    rows << build_row(source_text: nil, quantity:, unit: item.unit, supply_item_id: item.id)
  end

  def source_host
    URI.parse(source_url.to_s).host
  rescue URI::InvalidURIError
    nil
  end

  # Creates the recipe and its ingredients, or returns false with errors on the recipe fields and each row.
  def save
    @recipe = Recipe.new(home:, created_by:, name:, servings:, meal_type: meal_type.presence, instructions:, source_url: source_url.presence)
    items = catalog.where(id: rows.map(&:supply_item_id).compact_blank).index_by(&:id)
    ingredients = rows.map do |row|
      row.errors = []
      if row.supply_item_id.blank?
        row.errors << I18n.t("recipe_imports.row.not_matched")
        next
      end
      supply_item = items.fetch(row.supply_item_id) { raise ActiveRecord::RecordNotFound }
      @recipe.ingredients.build(supply_item:, quantity: row.quantity, unit: row.unit.presence).tap do |ingredient|
        ingredient.validate
        row.errors.concat(ingredient.errors.full_messages_for(:quantity))
      end
    end
    recipe_valid = @recipe.valid?
    @recipe.errors.each { |error| errors.add(error.attribute.in?(%i[name servings meal_type instructions source_url]) ? error.attribute : :base, error.message) }
    return false unless recipe_valid && rows.all? { |row| row.errors.empty? } && ingredients.all?

    Recipe.transaction { @recipe.save! }
    true
  end

  private

  def build_row(row)
    row = row.to_h.symbolize_keys
    Row.new(source_text: row[:source_text].presence, quantity: row[:quantity], unit: row[:unit].presence,
      supply_item_id: row[:supply_item_id].presence, errors: Array(row[:errors]))
  end
end
