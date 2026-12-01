require "rails_helper"

RSpec.describe "Shopping list generation", type: :system do
  around do |example|
    travel_to(Time.zone.local(2026, 12, 3, 10)) { example.run }
  end

  def sign_in(account)
    visit "/login"
    fill_in "email", with: account.email
    fill_in "password", with: "a sufficiently long password"
    find("form[action='/login']").find("[type=submit]").click
    expect(page).not_to have_current_path("/login", ignore_query: true)
    wait_for_turbo
  end

  it "lets the House Manager generate the week's list, regenerate it, and approve it into a pending order" do
    scenario = maple_week
    marcus = create(:membership, home: scenario.home, role: "house_manager", user: create(:user, name: "Marcus Lee")).user
    sign_in marcus

    visit shopping_list_path(scenario.shopping_list)
    expect(page).to have_css("h1", text: "Shopping list · week of December 7, 2026")
    expect(page).to have_text("Maple House · 5 residents")
    click_button "Generate"
    wait_for_turbo

    turkey = find("tr", text: "Frozen ground turkey")
    expect(turkey.all("th, td").map { |cell| cell.text.squish }).to eq(["Frozen ground turkey", "1 lb", "1", "2", "2 lb", "0 of 2 received"])
    expect(find("tr", text: "Whole milk").all("td").map(&:text)).to eq(["0.6 gallon", "1", "1", "1 gallon", "0 of 1 received"])
    expect(page).to have_no_css("tr", text: "Large eggs")

    scenario.stock[:paper_towels].update!(on_hand: 20)
    click_button "Regenerate"
    wait_for_turbo
    expect(page).to have_no_css("tr", text: "Paper towels")

    click_button "Approve"
    wait_for_turbo
    expect(page).to have_no_button("Regenerate")
    expect(scenario.shopping_list.reload.purchase_order).to have_attributes(status: "pending")
  end
end
