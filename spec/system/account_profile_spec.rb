require "rails_helper"

RSpec.describe "Account profile forms", type: :system do
  it "edits the record through its form" do
    record = create(:user, name: "name")

    submitted_values = {name: "name_updated"}

    expect(record.name).not_to eq(submitted_values.fetch(:name))

    visit "/login"
    fill_in "email", with: record.email
    fill_in "password", with: "a sufficiently long password"
    find("form[action='/login']").find("[type=submit]").click
    expect(page).not_to have_current_path("/login", ignore_query: true)
    wait_for_turbo

    visit edit_account_path

    within "main form" do
      fill_in "user[name]", with: submitted_values.fetch(:name)
      find("[type=submit]").click
    end
    wait_for_turbo

    expect(page).to have_content(I18n.t("accounts.update.success"))

    expect(record.reload).to have_attributes(**submitted_values)
  end
end
