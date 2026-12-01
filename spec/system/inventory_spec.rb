require "rails_helper"

RSpec.describe "Home inventory", type: :system do
  def sign_in(account)
    visit "/login"
    fill_in "email", with: account.email
    fill_in "password", with: "a sufficiently long password"
    find("form[action='/login']").find("[type=submit]").click
    expect(page).not_to have_current_path("/login", ignore_query: true)
    wait_for_turbo
  end

  def maple
    owner = create(:user, name: "Dana Okafor")
    home = create(:home, owner:, name: "Maple House")
    oats = create(:stock_level, home:, supply_item: create(:supply_item, owner:, name: "Rolled oats", unit: "lb"), on_hand: 3, buffer_quantity: 2)
    milk = create(:stock_level, home:, supply_item: create(:supply_item, owner:, name: "Whole milk", unit: "gallon", storage_type: "refrigerated"), on_hand: 1, buffer_quantity: 1)
    waffles = create(:supply_item, owner:, name: "Frozen whole grain waffles", unit: "box", storage_type: "frozen")
    marcus = create(:membership, home:, role: "house_manager", user: create(:user, name: "Marcus Lee")).user
    {owner:, home:, oats:, milk:, waffles:, marcus:}
  end

  it "logs usage from an item's row and the on hand drops" do
    data = maple
    sign_in data[:marcus]

    visit home_stock_levels_path(data[:home])
    expect(page).to have_css("h2", text: "Pantry")
    expect(page).to have_css("h2", text: "Refrigerated")
    within("#inventory_stock_level_#{data[:oats].id}") { click_link "Log usage" }
    wait_for_turbo

    expect(page).to have_css("h1", text: "Log usage or items received")
    expect(page).to have_text("Logged by Marcus Lee.")
    expect(page).to have_select("Kind", selected: "Used")
    expect(page).to have_text("Rolled oats")
    fill_in "Quantity", with: "1.5"
    click_button "Create Inventory log entry"
    wait_for_turbo

    expect(data[:oats].reload.on_hand).to eq(BigDecimal("1.5"))
  end

  it "adds an item from the Owner's catalog, then removes one" do
    data = maple
    sign_in data[:marcus]

    visit home_stock_levels_path(data[:home])
    within("#add-item") do
      select "Frozen whole grain waffles", from: "Supply item (Owner's catalog)"
      fill_in "On hand", with: "0"
      click_button "Add to inventory"
    end
    wait_for_turbo

    expect(page).to have_css("h2", text: "Frozen")
    expect(page).to have_css(".ledger-what", text: "Frozen whole grain waffles")

    within("#inventory_stock_level_#{data[:milk].id}") { click_button "Remove" }
    wait_for_turbo
    expect(page).to have_no_css("#inventory_stock_level_#{data[:milk].id}")
    expect(StockLevel.exists?(data[:milk].id)).to be(false)
  end
end
