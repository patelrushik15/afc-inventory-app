require "rails_helper"

RSpec.describe "Planned meal change requests forms", type: :system do
  it "creates a record" do
    account = create(:user)

    related_home = create(:home, owner: account)

    related_weekly_menu = create(:weekly_menu, home: related_home)

    parent_record = create(:planned_meal, weekly_menu: related_weekly_menu)

    selected_proposed_main_recipe = create(:recipe, home: nil, created_by: account, name: "name_updated")

    selected_proposed_alternative_recipe = selected_proposed_main_recipe

    existing_ids = MenuChangeRequest.pluck(:id)

    submitted_values = {proposed_main_recipe_id: selected_proposed_main_recipe.id, proposed_alternative_recipe_id: selected_proposed_alternative_recipe.id, reason: "reason"}

    visit "/login"
    fill_in "email", with: account.email
    fill_in "password", with: "a sufficiently long password"
    find("form[action='/login']").find("[type=submit]").click
    expect(page).not_to have_current_path("/login", ignore_query: true)
    wait_for_turbo

    visit new_planned_meal_change_request_path(parent_record)

    within "main form" do
      reference_field = find(:select, "menu_change_request[proposed_main_recipe_id]", visible: :all, disabled: true)
      reference_trigger = find_by_id(reference_field["data-enhanced-id"])
      reference_trigger.click
      expect(reference_trigger).to match_selector("[aria-expanded=true][aria-controls]")
      reference_popup = page.document.find_by_id(reference_trigger["aria-controls"])
      reference_popup.find("input").send_keys(selected_proposed_main_recipe.name)
      reference_popup.find("[role=option]", text: selected_proposed_main_recipe.name, exact_text: true).click
      expect(reference_trigger).to match_selector("[aria-expanded=false]")
      reference_field = find(:select, "menu_change_request[proposed_alternative_recipe_id]", visible: :all, disabled: true)
      reference_trigger = find_by_id(reference_field["data-enhanced-id"])
      reference_trigger.click
      expect(reference_trigger).to match_selector("[aria-expanded=true][aria-controls]")
      reference_popup = page.document.find_by_id(reference_trigger["aria-controls"])
      reference_popup.find("input").send_keys(selected_proposed_alternative_recipe.name)
      reference_popup.find("[role=option]", text: selected_proposed_alternative_recipe.name, exact_text: true).click
      expect(reference_trigger).to match_selector("[aria-expanded=false]")
      fill_in "menu_change_request[reason]", with: submitted_values.fetch(:reason)
      find("[type=submit]").click
    end
    wait_for_turbo

    expect(page).to have_content(I18n.t("planned_meals.change_requests.create.success"))

    record = MenuChangeRequest.where.not(id: existing_ids).sole

    expect(record).to have_attributes(**submitted_values)

    expect(record.requested_by_id).to eq(account.id)

    expect(record.planned_meal_id).to eq(parent_record.id)
  end
end
