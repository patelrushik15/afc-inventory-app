class CensusEntriesController < ApplicationController
  before_action :authenticate
  before_action :set_census_entry, only: %i[edit update destroy]
  verify_authorized

  def show
    @census_entry = authorized_scope(CensusEntry.all, type: :active_record_relation, as: :read, with: CensusEntryPolicy).preload({home: :memberships}, :recorded_by).find(params.expect(:id))
    authorize! @census_entry, to: :read?, with: CensusEntryPolicy
  end

  def edit
    authorize! @census_entry, to: :manage?, with: CensusEntryPolicy
  end

  def update
    authorize! @census_entry, to: :manage?, with: CensusEntryPolicy
    if @census_entry.update(census_entry_params)
      redirect_to census_entry_path(@census_entry), status: :see_other,
        success: t(".success")
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    authorize! @census_entry, to: :destroy?, with: CensusEntryPolicy
    destination = allowed_to?(:read?, @census_entry.home, with: HomePolicy) ? home_path(@census_entry.home) : root_path
    @census_entry.destroy!
    redirect_to destination, status: :see_other,
      success: t(".success")
  end

  private

  def set_census_entry
    @census_entry = authorized_scope(CensusEntry.all, type: :active_record_relation, as: :manage, with: CensusEntryPolicy).preload({home: :memberships}).find(params.expect(:id))
  end

  def census_entry_params
    params.expect(census_entry: [:effective_on, :resident_count])
  end
end
