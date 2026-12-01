require "rails_helper"

RSpec.describe "WeeklyMenu", type: :request do
  include ActionView::RecordIdentifier

  it "index lists accessible records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get weekly_menus_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record, :list))
  end

  it "index prevents a guest from accessing protected records" do
    get weekly_menus_path
    expect(response).to redirect_to("/login")
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(weekly_menus_path)
  end

  it "index prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:weekly_menu, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get weekly_menus_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).not_to include(dom_id(record, :list))
  end

  it "show shows the requested record" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get weekly_menu_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record))
  end

  it "show prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)
    get weekly_menu_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(weekly_menu_path(record))
  end

  it "show prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:weekly_menu, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get weekly_menu_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "edit accepts a permitted edit request" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_weekly_menu_path(record)
    expect(response).to have_http_status(:ok)
  end

  it "edit prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)
    get edit_weekly_menu_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(edit_weekly_menu_path(record))
  end

  it "edit prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:weekly_menu, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_weekly_menu_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "edit_standard_week_options lists the standard weeks whose name contains the search, ignoring case" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    matching = create(:standard_week, owner: user, name: "name_updated")
    create(:standard_week, owner: user, name: "name")
    get edit_weekly_menu_standard_week_options_path(record), params: {q: matching.name.upcase}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([{"label" => matching.name, "value" => matching.id}])
  end

  it "edit_standard_week_options lists at most 20 standard weeks" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    21.times do
      create(:standard_week, owner: user)
    end
    get edit_weekly_menu_standard_week_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.length).to eq(20)
  end

  it "edit_standard_week_options matches % and _ in the search literally" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    create(:standard_week, owner: user, name: "name_updated")
    get edit_weekly_menu_standard_week_options_path(record), params: {q: "%_"}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([])
  end

  it "edit_standard_week_options ignores a NUL byte in the search" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    matching = create(:standard_week, owner: user, name: "name_updated")
    get edit_weekly_menu_standard_week_options_path(record), params: {q: "#{matching.name}\u0000"}
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("value")).to include(matching.id)
  end

  it "edit_standard_week_options never lists another account's standard weeks" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    accessible = create(:standard_week, owner: user)
    other_user = create(:user)
    inaccessible = create(:standard_week, owner: other_user)
    get edit_weekly_menu_standard_week_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:ok)
    values = response.parsed_body.pluck("value")
    expect(values).to include(accessible.id)
    expect(values).not_to include(inaccessible.id)
  end

  it "edit_standard_week_options refuses a signed-out request" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)
    get edit_weekly_menu_standard_week_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  it "edit_standard_week_options refuses another account's record" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:weekly_menu, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get edit_weekly_menu_standard_week_options_path(record), params: {q: ""}
    expect(response).to have_http_status(:not_found)
  end

  it "update persists the submitted changes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    week_of_value = Date.new(2000, 1, 2, Date::GREGORIAN)
    expect(record.week_of).not_to eq(week_of_value)
    patch weekly_menu_path(record), params: {weekly_menu: {week_of: week_of_value, standard_week_id: nil}}
    record.reload
    expect(response).to have_http_status(:redirect)
    expect(response.location).to be_present
    expect(record.week_of).to eq(week_of_value)
    expect(record.standard_week_id).to eq(nil)
  end

  it "update rejects a missing week_of without persisting changes" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    original_attributes = record.attributes
    patch weekly_menu_path(record), params: {weekly_menu: {standard_week_id: nil, week_of: nil}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "update prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)
    week_of_value = Date.new(2000, 1, 2, Date::GREGORIAN)
    original_attributes = record.attributes
    patch weekly_menu_path(record), params: {weekly_menu: {week_of: week_of_value, standard_week_id: nil}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to redirect_to("/login")
  end

  it "update prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:weekly_menu, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    week_of_value = Date.new(2000, 1, 2, Date::GREGORIAN)
    original_attributes = record.attributes
    patch weekly_menu_path(record), params: {weekly_menu: {week_of: week_of_value, standard_week_id: nil}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:not_found)
  end

  it "update rejects an inaccessible standard_week" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)
    other_user = create(:user)
    inaccessible_standard_week = create(:standard_week, owner: other_user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    week_of_value = Date.new(2000, 1, 2, Date::GREGORIAN)
    original_attributes = record.attributes
    patch weekly_menu_path(record), params: {weekly_menu: {week_of: week_of_value, standard_week_id: inaccessible_standard_week.id}}
    expect(record.reload.attributes).to eq(original_attributes)
    expect(response).to have_http_status(:not_found)
  end

  it "destroy removes the requested record" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete weekly_menu_path(record)
    }.to change { WeeklyMenu.exists?(record.id) }.from(true).to(false)
    expect(response).to have_http_status(:redirect)
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "destroy prevents a guest from accessing protected records" do
    user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:weekly_menu, home: related_home)
    expect {
      delete weekly_menu_path(record)
    }.not_to change { WeeklyMenu.exists?(record.id) }
    expect(response).to redirect_to("/login")
  end

  it "destroy prevents another account from accessing protected records" do
    owner = create(:user)
    related_home = create(:home, owner: owner)
    record = create(:weekly_menu, home: related_home)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    expect {
      delete weekly_menu_path(record)
    }.not_to change { WeeklyMenu.exists?(record.id) }
    expect(response).to have_http_status(:not_found)
  end
end
