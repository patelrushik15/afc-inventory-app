require "rails_helper"

RSpec.describe RecipeImport::Parser do
  it "reads a Recipe object: name, servings from recipeYield, meal type, instructions, and ingredient lines" do
    draft = described_class.parse(recipe_page(RecipePages::CHILI))

    expect(draft).to have_attributes(name: "Easy turkey chili", servings: 8, meal_type: "dinner",
      instructions: "Brown the turkey.\nAdd beans and vegetables. Simmer 30 minutes.",
      ingredient_lines: ["2 lb ground turkey", "3 cans black beans", "1 bag frozen vegetables", "1 tbsp chili powder"])
  end

  it "finds the Recipe inside an @graph" do
    graph = {"@context" => "https://schema.org", "@graph" => [{"@type" => "WebPage", "name" => "Page"}, RecipePages::CHILI.except("@context")]}

    expect(described_class.parse(recipe_page(graph)).name).to eq("Easy turkey chili")
  end

  it "finds the Recipe in a top-level array and when @type is an array" do
    recipe = RecipePages::CHILI.merge("@type" => ["Recipe", "NewsArticle"])

    expect(described_class.parse(recipe_page([{"@type" => "Organization", "name" => "Site"}, recipe])).name).to eq("Easy turkey chili")
  end

  it "skips JSON-LD blocks that are not valid JSON and reads the next one" do
    expect(described_class.parse(recipe_page("{not json", RecipePages::CHILI)).name).to eq("Easy turkey chili")
  end

  it "reads instructions given as text, as HowToSections, and strips markup and entities" do
    sections = RecipePages::CHILI.merge(
      "name" => "Chili &amp; <b>beans</b>",
      "recipeYield" => 6,
      "recipeInstructions" => [{"@type" => "HowToSection", "name" => "Cook", "itemListElement" => [{"@type" => "HowToStep", "text" => "<p>Brown the turkey.</p>"}]}]
    )
    draft = described_class.parse(recipe_page(sections))
    expect(draft).to have_attributes(name: "Chili & beans", servings: 6, instructions: "Cook\nBrown the turkey.")

    expect(described_class.parse(recipe_page(RecipePages::CHILI.merge("recipeInstructions" => "Stir well."))).instructions).to eq("Stir well.")
  end

  it "leaves servings and meal type blank when the page does not give them" do
    draft = described_class.parse(recipe_page(RecipePages::CHILI.merge("recipeYield" => "a crowd", "recipeCategory" => "Soup")))

    expect(draft).to have_attributes(servings: nil, meal_type: nil)
  end

  it "returns nil for a page with no Recipe data" do
    expect(described_class.parse(recipe_page({"@type" => "Article", "name" => "News"}))).to be_nil
    expect(described_class.parse("<html><body>Just text</body></html>")).to be_nil
  end
end
