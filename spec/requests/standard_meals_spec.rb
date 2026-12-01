require "rails_helper"

RSpec.describe "StandardMeal", type: :request do
  include ActionView::RecordIdentifier

  it "show shows the requested record" do
    user = create(:user)
    descriptor_record = create(:recipe, home: nil, created_by: user)
    related_standard_week = create(:standard_week, owner: user)
    record = create(:standard_meal, standard_week: related_standard_week, main_recipe: descriptor_record)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get standard_meal_path(record)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include(record.main_recipe.name)
    expect(response.parsed_body.css("[id]").pluck("id")).to include(dom_id(record))
  end

  it "show prevents a guest from accessing protected records" do
    user = create(:user)
    related_standard_week = create(:standard_week, owner: user)
    record = create(:standard_meal, standard_week: related_standard_week)
    get standard_meal_path(record)
    expect(response).to redirect_to("/login")
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to redirect_to(standard_meal_path(record))
  end

  it "show prevents another account from accessing protected records" do
    owner = create(:user)
    related_standard_week = create(:standard_week, owner: owner)
    record = create(:standard_meal, standard_week: related_standard_week)
    user = create(:user)
    post "/login", params: {email: user.email, password: "a sufficiently long password"}
    expect(response).to have_http_status(:redirect)
    get standard_meal_path(record)
    expect(response).to have_http_status(:not_found)
  end
end
