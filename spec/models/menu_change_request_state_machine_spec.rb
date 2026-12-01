require "rails_helper"

RSpec.describe MenuChangeRequest, type: :model do
  it "status begins in requested" do
    expect(described_class.new.status).to eq("requested")
  end

  it "status admits only its closed state set" do
    record = described_class.new
    record.write_attribute(:status, "outside_the_closed_state_set")
    record.validate

    expect(record.errors[:status]).not_to be_empty

    ["requested", "approved", "rejected"].each do |state|
      in_domain = described_class.new
      in_domain.write_attribute(:status, state)
      in_domain.validate

      expect(in_domain.errors[:status]).to be_empty
    end
  end

  it "status rejects direct assignment" do
    record = described_class.new
    original = record.status

    expect do
      record.status = "approved"
    end.to raise_error(AASM::NoDirectAssignmentError)
    expect(record.status).to eq(original)
  end

  it "approve transitions status from requested" do
    record = build(:menu_change_request)
    record.write_attribute(:status, "requested")
    effect_before = Time.current

    record.save!

    expect(record.may_approve?).to be(true)
    record.approve!
    record.reload
    expect(record.status).to eq("approved")
    expect(record.approved?).to be(true)
    expect(record.decided_at).to be_between(effect_before, Time.current).inclusive
  end

  it "approve rejects status from approved" do
    record = build(:menu_change_request)
    record.write_attribute(:status, "approved")
    effect_before = Time.utc(2001, 2, 3, 4, 5, 6)
    record.decided_at = effect_before

    record.save!

    expect(record.may_approve?).to be(false)
    expect { record.approve! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("approved")
    expect(record.decided_at).to eq(effect_before)
  end

  it "approve rejects status from rejected" do
    record = build(:menu_change_request)
    record.write_attribute(:status, "rejected")
    effect_before = Time.utc(2001, 2, 3, 4, 5, 6)
    record.decided_at = effect_before

    record.save!

    expect(record.may_approve?).to be(false)
    expect { record.approve! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("rejected")
    expect(record.decided_at).to eq(effect_before)
  end

  it "reject transitions status from requested" do
    record = build(:menu_change_request)
    record.write_attribute(:status, "requested")
    effect_before = Time.current

    record.save!

    expect(record.may_reject?).to be(true)
    record.reject!
    record.reload
    expect(record.status).to eq("rejected")
    expect(record.rejected?).to be(true)
    expect(record.decided_at).to be_between(effect_before, Time.current).inclusive
  end

  it "reject rejects status from approved" do
    record = build(:menu_change_request)
    record.write_attribute(:status, "approved")
    effect_before = Time.utc(2001, 2, 3, 4, 5, 6)
    record.decided_at = effect_before

    record.save!

    expect(record.may_reject?).to be(false)
    expect { record.reject! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("approved")
    expect(record.decided_at).to eq(effect_before)
  end

  it "reject rejects status from rejected" do
    record = build(:menu_change_request)
    record.write_attribute(:status, "rejected")
    effect_before = Time.utc(2001, 2, 3, 4, 5, 6)
    record.decided_at = effect_before

    record.save!

    expect(record.may_reject?).to be(false)
    expect { record.reject! }.to raise_error(AASM::InvalidTransition)
    record.reload
    expect(record.status).to eq("rejected")
    expect(record.decided_at).to eq(effect_before)
  end

  it "approve replaces the planned meal's main recipe and keeps its alternative" do
    owner = create(:user)
    pasta_bake = create(:recipe, name: "Cheesy pasta bake", created_by: owner)
    turkey_chili = create(:recipe, name: "Turkey chili", created_by: owner)
    bean_rice_bowls = create(:recipe, name: "Black bean and rice bowls", created_by: owner)
    standard_dinner = create(:standard_meal, day: "monday", meal: "dinner", main_recipe: turkey_chili, alternative_recipe: pasta_bake)
    maple = create(:home, owner: owner)
    birch = create(:home, owner: owner)
    maple_dinner = create(:planned_meal, weekly_menu: create(:weekly_menu, home: maple), day: "monday", meal: "dinner", main_recipe: turkey_chili, alternative_recipe: pasta_bake)
    birch_dinner = create(:planned_meal, weekly_menu: create(:weekly_menu, home: birch), day: "monday", meal: "dinner", main_recipe: turkey_chili, alternative_recipe: pasta_bake)
    request = create(:menu_change_request, planned_meal: maple_dinner, proposed_main_recipe: bean_rice_bowls, proposed_alternative_recipe: nil)

    request.approve!

    expect(request.reload).to be_approved
    expect(maple_dinner.reload).to have_attributes(main_recipe: bean_rice_bowls, alternative_recipe: pasta_bake)
    expect(birch_dinner.reload).to have_attributes(main_recipe: turkey_chili, alternative_recipe: pasta_bake)
    expect(standard_dinner.reload).to have_attributes(main_recipe: turkey_chili, alternative_recipe: pasta_bake)
  end

  it "approve replaces only the alternative recipe when only an alternative is proposed" do
    planned_meal = create(:planned_meal)
    main_recipe = planned_meal.main_recipe
    veggie_scramble = create(:recipe, name: "Veggie scrambled eggs")
    request = create(:menu_change_request, planned_meal: planned_meal, proposed_main_recipe: nil, proposed_alternative_recipe: veggie_scramble)

    request.approve!

    expect(planned_meal.reload).to have_attributes(main_recipe: main_recipe, alternative_recipe: veggie_scramble)
  end

  it "approve replaces both recipes when both are proposed" do
    planned_meal = create(:planned_meal)
    new_main = create(:recipe)
    new_alternative = create(:recipe)
    request = create(:menu_change_request, planned_meal: planned_meal, proposed_main_recipe: new_main, proposed_alternative_recipe: new_alternative)

    request.approve!

    expect(planned_meal.reload).to have_attributes(main_recipe: new_main, alternative_recipe: new_alternative)
  end

  it "approve leaves the request requested when the planned meal cannot be saved" do
    planned_meal = create(:planned_meal)
    original_main = planned_meal.main_recipe
    request = create(:menu_change_request, planned_meal: planned_meal)
    allow(request).to receive(:planned_meal).and_return(planned_meal)
    allow(planned_meal).to receive(:save!).and_raise(ActiveRecord::RecordInvalid.new(planned_meal))

    expect { request.approve! }.to raise_error(ActiveRecord::RecordInvalid)

    expect(request.reload).to be_requested
    expect(request.decided_at).to be_nil
    expect(planned_meal.reload.main_recipe).to eq(original_main)
  end

  it "reject leaves the planned meal unchanged" do
    planned_meal = create(:planned_meal)
    original_main = planned_meal.main_recipe
    original_alternative = planned_meal.alternative_recipe
    request = create(:menu_change_request, planned_meal: planned_meal, proposed_alternative_recipe: create(:recipe))

    request.reject!

    expect(planned_meal.reload).to have_attributes(main_recipe: original_main, alternative_recipe: original_alternative)
  end
end
