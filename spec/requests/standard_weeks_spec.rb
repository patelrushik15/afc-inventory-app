require "rails_helper"

RSpec.describe "StandardWeek", type: :request do
  include ActionView::RecordIdentifier

  it "index lists accessible records" do
    user = create(:user)
    record = create(:standard_week, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get standard_weeks_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.name)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record, :list))
  end

  it "index prevents a guest from accessing protected records" do
    get standard_weeks_path
    expect(response).to redirect_to("/login")
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(standard_weeks_path)
  end

  it "index prevents another account from accessing protected records" do
    owner = create(:user)
    record = create(:standard_week, owner: owner)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get standard_weeks_path
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css("[id]").pluck("id")).not_to include(dom_id(record, :list))
  end

  it "show shows the requested record" do
    user = create(:user)
    record = create(:standard_week, owner: user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get standard_week_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.name)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record))
  end

  it "show prevents a guest from accessing protected records" do
    user = create(:user)
    record = create(:standard_week, owner: user)
    get standard_week_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(standard_week_path(record))
  end

  it "show prevents another account from accessing protected records" do
    owner = create(:user)
    record = create(:standard_week, owner: owner)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get standard_week_path(record)
    expect(response).to have_http_status(:not_found)
  end

  it "new prevents a guest from accessing protected records" do
    get new_standard_week_path
    expect(response).to redirect_to("/login")
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(new_standard_week_path)
  end

  it "create prevents a guest from accessing protected records" do
    name_value = "name"
    week_number_value = 1
    expect {
      post standard_weeks_path, params: {standard_week: {name: name_value, week_number: week_number_value}}
    }.not_to change(StandardWeek, :count)
    expect(response).to redirect_to("/login")
  end
end
