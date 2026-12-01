require "rails_helper"
require "action_policy/rspec"

RSpec.describe MealServicePolicy do
  it "allows manage only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    related_planned_meal = create(:planned_meal, weekly_menu: related_weekly_menu)
    record = create(:meal_service, planned_meal: related_planned_meal)

    expect(described_class.new(record, user: user).apply(:manage?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:manage?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(build(:meal_service, planned_meal: nil), user: user).apply(:manage?)).to be_falsey
  end

  it "allows manage on exactly the records in the manage scope" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    related_planned_meal = create(:planned_meal, weekly_menu: related_weekly_menu)
    allowed_meal_service = create(:meal_service, planned_meal: related_planned_meal)
    related_home_2 = create(:home, owner: other_user)
    related_weekly_menu_2 = create(:weekly_menu, home: related_home_2)
    related_planned_meal_2 = create(:planned_meal, weekly_menu: related_weekly_menu_2)
    other_meal_service = create(:meal_service, planned_meal: related_planned_meal_2)

    allowed_records = lambda do |account|
      MealService.preload(planned_meal: {weekly_menu: :home}).select { |meal_service| described_class.new(meal_service, user: account).apply(:manage?) }
    end

    expect(allowed_records.call(user)).to include(allowed_meal_service)
    expect(allowed_records.call(user)).not_to include(other_meal_service)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(MealService.all, type: :active_record_relation, name: :manage)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "allows read only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    related_planned_meal = create(:planned_meal, weekly_menu: related_weekly_menu)
    record = create(:meal_service, planned_meal: related_planned_meal)

    expect(described_class.new(record, user: user).apply(:read?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:read?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(build(:meal_service, planned_meal: nil), user: user).apply(:read?)).to be_falsey
  end

  it "allows read on exactly the records in the read scope" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    related_weekly_menu = create(:weekly_menu, home: related_home)
    related_planned_meal = create(:planned_meal, weekly_menu: related_weekly_menu)
    allowed_meal_service = create(:meal_service, planned_meal: related_planned_meal)
    related_home_2 = create(:home, owner: other_user)
    related_weekly_menu_2 = create(:weekly_menu, home: related_home_2)
    related_planned_meal_2 = create(:planned_meal, weekly_menu: related_weekly_menu_2)
    other_meal_service = create(:meal_service, planned_meal: related_planned_meal_2)

    allowed_records = lambda do |account|
      MealService.preload(planned_meal: {weekly_menu: {home: :memberships}}).select { |meal_service| described_class.new(meal_service, user: account).apply(:read?) }
    end

    expect(allowed_records.call(user)).to include(allowed_meal_service)
    expect(allowed_records.call(user)).not_to include(other_meal_service)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(MealService.all, type: :active_record_relation, name: :read)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "uses manage permissions for destroy" do
    policy = described_class.new(user: nil)
    expect(:destroy?).to be_an_alias_of(policy, :manage?)
  end
end
