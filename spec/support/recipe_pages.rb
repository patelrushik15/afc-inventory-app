# Recipe pages for import specs, and a stub for the address a host resolves to (the fetcher checks it before
# connecting; WebMock then answers the request).
module RecipePages
  CHILI = {
    "@context" => "https://schema.org",
    "@type" => "Recipe",
    "name" => "Easy turkey chili",
    "recipeYield" => ["8", "8 servings"],
    "recipeCategory" => "Dinner",
    "recipeIngredient" => ["2 lb ground turkey", "3 cans black beans", "1 bag frozen vegetables", "1 tbsp chili powder"],
    "recipeInstructions" => [
      {"@type" => "HowToStep", "text" => "Brown the turkey."},
      {"@type" => "HowToStep", "text" => "Add beans and vegetables. Simmer 30 minutes."}
    ]
  }.freeze

  def recipe_page(*json_ld)
    scripts = json_ld.map { |data| %(<script type="application/ld+json">#{data.is_a?(String) ? data : JSON.generate(data)}</script>) }
    "<!doctype html><html><head><title>Recipe</title>#{scripts.join}</head><body><h1>Recipe</h1></body></html>"
  end

  def resolve_host(host, address = "93.184.216.34")
    allow(Resolv).to receive(:getaddresses).and_call_original
    allow(Resolv).to receive(:getaddresses).with(host).and_return([address])
  end

  def stub_recipe_page(url, body, status: 200, headers: {"Content-Type" => "text/html"})
    resolve_host(URI.parse(url).host)
    stub_request(:get, url).to_return(status:, body:, headers:)
  end
end

RSpec.configure do |config|
  config.include RecipePages
end
