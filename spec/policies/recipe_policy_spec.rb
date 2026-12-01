require "rails_helper"
require "action_policy/rspec"

RSpec.describe RecipePolicy do
  it "allows manage only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    record = create(:recipe, home: related_home)

    expect(described_class.new(record, user: user).apply(:manage?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:manage?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:manage?)).to be_falsey
  end

  it "allows manage on exactly the records in the manage scope" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    allowed_recipe = create(:recipe, home: related_home)
    related_home_2 = create(:home, owner: other_user)
    other_recipe = create(:recipe, home: related_home_2)

    allowed_records = lambda do |account|
      Recipe.preload(home: :memberships).select { |recipe| described_class.new(recipe, user: account).apply(:manage?) }
    end

    expect(allowed_records.call(user)).to include(allowed_recipe)
    expect(allowed_records.call(user)).not_to include(other_recipe)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(Recipe.all, type: :active_record_relation, name: :manage)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "allows read only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    record = create(:recipe, home: nil, created_by: user)

    expect(described_class.new(record, user: user).apply(:read?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:read?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:read?)).to be_falsey
  end

  it "allows read on exactly the records in the read scope" do
    user = create(:user)
    other_user = create(:user)
    allowed_recipe = create(:recipe, home: nil, created_by: user)
    related_home_2 = create(:home, owner: user)
    allowed_recipe_2 = create(:recipe, home: related_home_2)
    other_recipe = create(:recipe, home: nil, created_by: other_user)
    related_home_4 = create(:home, owner: other_user)
    other_recipe_2 = create(:recipe, home: related_home_4)

    allowed_records = lambda do |account|
      Recipe.preload(created_by: {owned_homes: :memberships}, home: :memberships).select { |recipe| described_class.new(recipe, user: account).apply(:read?) }
    end

    expect(allowed_records.call(user)).to include(allowed_recipe, allowed_recipe_2)
    expect(allowed_records.call(user)).not_to include(other_recipe, other_recipe_2)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(Recipe.all, type: :active_record_relation, name: :read)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "uses manage permissions for destroy" do
    policy = described_class.new(user: nil)
    expect(:destroy?).to be_an_alias_of(policy, :manage?)
  end
end
