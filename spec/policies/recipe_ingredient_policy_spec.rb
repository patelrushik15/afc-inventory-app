require "rails_helper"
require "action_policy/rspec"

RSpec.describe RecipeIngredientPolicy do
  it "allows manage only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    related_recipe = create(:recipe, home: related_home)
    record = create(:recipe_ingredient, recipe: related_recipe)

    expect(described_class.new(record, user: user).apply(:manage?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:manage?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:manage?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:manage?)).to be_falsey
    expect(described_class.new(build(:recipe_ingredient, recipe: nil), user: user).apply(:manage?)).to be_falsey
  end

  it "allows manage on exactly the records in the manage scope" do
    user = create(:user)
    other_user = create(:user)
    related_home = create(:home, owner: user)
    related_recipe = create(:recipe, home: related_home)
    allowed_recipe_ingredient = create(:recipe_ingredient, recipe: related_recipe)

    allowed_records = lambda do |account|
      RecipeIngredient.preload(recipe: {home: :memberships}).select { |recipe_ingredient| described_class.new(recipe_ingredient, user: account).apply(:manage?) }
    end

    expect(allowed_records.call(user)).to include(allowed_recipe_ingredient)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(RecipeIngredient.all, type: :active_record_relation, name: :manage)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "allows read only for the authorized account" do
    user = create(:user)
    other_user = create(:user)
    related_recipe = create(:recipe, home: nil, created_by: user)
    record = create(:recipe_ingredient, recipe: related_recipe)

    expect(described_class.new(record, user: user).apply(:read?)).to be_truthy
    expect(described_class.new(record, user: other_user).apply(:read?)).to be_falsey
    expect(described_class.new(record, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: user).apply(:read?)).to be_falsey
    expect(described_class.new(nil, user: nil).apply(:read?)).to be_falsey
    expect(described_class.new(build(:recipe_ingredient, recipe: nil), user: user).apply(:read?)).to be_falsey
  end

  it "allows read on exactly the records in the read scope" do
    user = create(:user)
    other_user = create(:user)
    related_recipe = create(:recipe, home: nil, created_by: user)
    allowed_recipe_ingredient = create(:recipe_ingredient, recipe: related_recipe)
    related_recipe_2 = create(:recipe, home: nil, created_by: other_user)
    other_recipe_ingredient = create(:recipe_ingredient, recipe: related_recipe_2)

    allowed_records = lambda do |account|
      RecipeIngredient.preload(recipe: [{created_by: {owned_homes: :memberships}}, {home: :memberships}]).select { |recipe_ingredient| described_class.new(recipe_ingredient, user: account).apply(:read?) }
    end

    expect(allowed_records.call(user)).to include(allowed_recipe_ingredient)
    expect(allowed_records.call(user)).not_to include(other_recipe_ingredient)
    [user, other_user, nil].each do |account|
      scope = described_class.new(user: account).apply_scope(RecipeIngredient.all, type: :active_record_relation, name: :read)
      expect(scope).to match_array(allowed_records.call(account))
    end
  end

  it "uses manage permissions for destroy" do
    policy = described_class.new(user: nil)
    expect(:destroy?).to be_an_alias_of(policy, :manage?)
  end
end
