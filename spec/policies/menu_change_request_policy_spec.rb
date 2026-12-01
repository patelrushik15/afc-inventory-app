require "rails_helper"

RSpec.describe MenuChangeRequestPolicy do
  it "allows decide only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    related_planned_meal = create(:planned_meal, weekly_menu: related_weekly_menu)
    record = create(:menu_change_request, planned_meal: related_planned_meal)

    expect(described_class.new(record, user: user).apply(:decide?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:decide?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:decide?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:decide?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:decide?)).to be_falsey
    expect(described_class.new(build(:menu_change_request, planned_meal: nil), user: user).apply(:decide?)).to be_falsey
  end

  it "allows decide on exactly the records in the decide scope" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    related_planned_meal = create(:planned_meal, weekly_menu: related_weekly_menu)
    allowed_menu_change_request = create(:menu_change_request, planned_meal: related_planned_meal)
    related_home_2 = create(:home, owner: other_user)
    related_weekly_menu_2 = create(:weekly_menu, home: related_home_2)
    related_planned_meal_2 = create(:planned_meal, weekly_menu: related_weekly_menu_2)
    other_menu_change_request = create(:menu_change_request, planned_meal: related_planned_meal_2)

    allowed_records = lambda do |account|
      MenuChangeRequest.preload(planned_meal: {weekly_menu: {home: :memberships}}).select { |menu_change_request| described_class.new(menu_change_request, user: account).apply(:decide?) }
    end

    expect(allowed_records.call(user)).to include(allowed_menu_change_request)
    expect(allowed_records.call(user)).not_to include(other_menu_change_request)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(MenuChangeRequest.all, type: :active_record_relation, name: :decide)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "allows read only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    related_planned_meal = create(:planned_meal, weekly_menu: related_weekly_menu)
    record = create(:menu_change_request, planned_meal: related_planned_meal)

    expect(described_class.new(record, user: user).apply(:read?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:read?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(build(:menu_change_request, planned_meal: nil), user: user).apply(:read?)).to be_falsey
  end

  it "allows read on exactly the records in the read scope" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    related_planned_meal = create(:planned_meal, weekly_menu: related_weekly_menu)
    allowed_menu_change_request = create(:menu_change_request, planned_meal: related_planned_meal)
    related_home_2 = create(:home, owner: other_user)
    related_weekly_menu_2 = create(:weekly_menu, home: related_home_2)
    related_planned_meal_2 = create(:planned_meal, weekly_menu: related_weekly_menu_2)
    other_menu_change_request = create(:menu_change_request, planned_meal: related_planned_meal_2)

    allowed_records = lambda do |account|
      MenuChangeRequest.preload(planned_meal: {weekly_menu: {home: :memberships}}).select { |menu_change_request| described_class.new(menu_change_request, user: account).apply(:read?) }
    end

    expect(allowed_records.call(user)).to include(allowed_menu_change_request)
    expect(allowed_records.call(user)).not_to include(other_menu_change_request)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(MenuChangeRequest.all, type: :active_record_relation, name: :read)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end
end
