require "rails_helper"

RSpec.describe "Home shopping lists", type: :request do
  it "new prevents a guest from accessing protected records" do
    parent_record = create(:home)
    get new_home_shopping_list_path(parent_record)
    expect(response).to redirect_to("/login")
  end

  it "create prevents a guest from accessing protected records" do
    parent_record = create(:home)
    submitted_values = {week_of: Date.new(2000, 1, 1, Date::GREGORIAN)}
    expect {
      post home_shopping_lists_path(parent_record), params: {shopping_list: submitted_values}
    }.not_to change(ShoppingList, :count)
    expect(response).to redirect_to("/login")
  end
end
