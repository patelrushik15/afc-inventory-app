require "rails_helper"

RSpec.describe "Home ordering rules", type: :request do
  def sign_in(user)
    reset!
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
  end

  def maple_rules
    owner = create(:user, name: "Dana Okafor")
    home = create(:home, owner:, name: "Maple House")
    turkey = create(:stock_level, home:, supply_item: create(:supply_item, owner:, name: "Frozen ground turkey", unit: "lb", storage_type: "frozen"),
      on_hand: 1, buffer_quantity: 2, pack_size: 1, minimum_order_quantity: 2)
    detergent = create(:stock_level, home:, supply_item: create(:supply_item, owner:, name: "Laundry detergent", unit: "bottle", storage_type: "household"),
      on_hand: 1, buffer_quantity: 1, pack_size: 1, expected_weekly_usage: BigDecimal("0.5"))
    oats = create(:stock_level, home:, supply_item: create(:supply_item, owner:, name: "Rolled oats", unit: "lb"), on_hand: 3, buffer_quantity: 2, pack_size: 5)
    marcus = create(:membership, home:, role: "house_manager").user
    {owner:, home:, turkey:, detergent:, oats:, marcus:}
  end

  def rule_inputs(page, stock_level)
    page.css("#rules_stock_level_#{stock_level.id} input").to_h { |input| [input["name"][/\[(\w+)\]\z/, 1], input["value"]] }
  end

  it "shows the Owner one editable table of the home's rules" do
    data = maple_rules
    sign_in data[:owner]

    get home_ordering_rules_path(data[:home])

    expect(response).to have_http_status(:ok)
    page = response.parsed_body
    expect(page.at_css("h1").text).to eq("Ordering rules · Maple House")
    expect(page.css("tbody th").map { |cell| cell.children.first.text.strip }).to eq(["Rolled oats", "Frozen ground turkey", "Laundry detergent"])
    expect(rule_inputs(page, data[:turkey])).to eq("buffer_quantity" => "2", "pack_size" => "1", "minimum_order_quantity" => "2", "expected_weekly_usage" => nil)
    expect(rule_inputs(page, data[:detergent])["expected_weekly_usage"]).to eq("0.5")
  end

  it "saves every row's rules and leaves on hand alone" do
    data = maple_rules
    sign_in data[:owner]

    patch home_ordering_rules_path(data[:home]), params: {stock_levels: {
      data[:turkey].id => {buffer_quantity: "3", pack_size: "1", minimum_order_quantity: "", expected_weekly_usage: ""},
      data[:oats].id => {buffer_quantity: "2", pack_size: "10", minimum_order_quantity: "10", expected_weekly_usage: "1.5"},
      data[:detergent].id => {buffer_quantity: "1", pack_size: "1", minimum_order_quantity: "", expected_weekly_usage: "0.5", on_hand: "99"}
    }}

    expect(response).to redirect_to(home_ordering_rules_path(data[:home]))
    expect(flash[:success]).to eq("Ordering rules saved.")
    expect(data[:turkey].reload).to have_attributes(buffer_quantity: 3, minimum_order_quantity: nil, on_hand: 1)
    expect(data[:oats].reload).to have_attributes(pack_size: 10, minimum_order_quantity: 10, expected_weekly_usage: BigDecimal("1.5"))
    expect(data[:detergent].reload.on_hand).to eq(1)
  end

  it "keeps the table open with errors on the invalid row and saves none of the rows" do
    data = maple_rules
    sign_in data[:owner]

    patch home_ordering_rules_path(data[:home]), params: {stock_levels: {
      data[:turkey].id => {buffer_quantity: "5"},
      data[:oats].id => {pack_size: "0", buffer_quantity: ""}
    }}

    expect(response).to have_http_status(:unprocessable_content)
    page = response.parsed_body
    expect(page.at_css("#stock_levels_#{data[:oats].id}_pack_size_errors").text).to include("must be greater than 0")
    expect(page.at_css("#stock_levels_#{data[:oats].id}_buffer_quantity")["aria-invalid"]).to eq("true")
    expect(page.at_css("#stock_levels_#{data[:turkey].id}_buffer_quantity")["value"]).to eq("5")
    expect(data[:turkey].reload.buffer_quantity).to eq(2)
    expect(data[:oats].reload.pack_size).to eq(5)
  end

  it "ignores rows from another home" do
    data = maple_rules
    other = create(:stock_level, home: create(:home, owner: data[:owner]), buffer_quantity: 1)
    sign_in data[:owner]

    patch home_ordering_rules_path(data[:home]), params: {stock_levels: {other.id => {buffer_quantity: "9"}}}

    expect(response).to redirect_to(home_ordering_rules_path(data[:home]))
    expect(other.reload.buffer_quantity).to eq(1)
  end

  it "refuses the House Manager and other staff (Owner only), and strangers" do
    data = maple_rules
    sign_in data[:marcus]
    get home_ordering_rules_path(data[:home])
    expect(response).to have_http_status(:forbidden)
    patch home_ordering_rules_path(data[:home]), params: {stock_levels: {data[:turkey].id => {buffer_quantity: "9"}}}
    expect(response).to have_http_status(:forbidden)
    expect(data[:turkey].reload.buffer_quantity).to eq(2)

    sign_in create(:user)
    get home_ordering_rules_path(data[:home])
    expect(response).to have_http_status(:not_found)
  end

  it "shows the Ordering rules section link only to the Owner" do
    data = maple_rules
    sign_in data[:owner]
    get home_stock_levels_path(data[:home])
    expect(response.parsed_body.css(".home-sections a").map(&:text)).to include("Ordering rules")

    sign_in data[:marcus]
    get home_stock_levels_path(data[:home])
    expect(response.parsed_body.css(".home-sections a").map(&:text)).not_to include("Ordering rules")
  end

  it "sends a guest to sign in" do
    data = maple_rules
    get home_ordering_rules_path(data[:home])
    expect(response).to redirect_to("/login")
  end
end
