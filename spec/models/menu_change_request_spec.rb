require "rails_helper"

RSpec.describe MenuChangeRequest, type: :model do
  subject { build(:menu_change_request) }

  it "is valid with the required data" do
    is_expected.to be_valid
  end

  it "requires reason" do
    is_expected.to validate_presence_of(:reason)
  end

  it "normalizes reason" do
    is_expected.to normalize(:reason).from(" \tMiXeD \n Text \t ").to("MiXeD \n Text")
  end

  it "allows decided_at to be absent" do
    is_expected.to allow_value(nil).for(:decided_at)
  end

  it "requires planned_meal" do
    record = build(:menu_change_request, planned_meal: nil)
    record.validate

    expect(record.errors[:planned_meal]).not_to be_empty
  end

  it "requires requested_by" do
    record = build(:menu_change_request, requested_by: nil)
    record.validate

    expect(record.errors[:requested_by]).not_to be_empty
  end

  it "enforces menu_change_request.proposes_a_recipe" do
    raise NotImplementedError,
      "menu_change_request.proposes_a_recipe is not written yet. Its owner description says what it enforces: A request proposes a main recipe, an alternative recipe, or both; with neither, add an error on the proposed main recipe. Replace this example with one that builds a record the rule rejects and expects its error."
  end
end
