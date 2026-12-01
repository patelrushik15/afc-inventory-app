class Homes::CensusEntriesController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate
  before_action :set_home
  verify_authorized
  verify_authorized_scoped only: %i[index]

  def index
    authorize! @home, to: :read?, with: HomePolicy
    @pagy, @census_entries = pagy(:offset, authorized_scope(@home.census_entries, type: :active_record_relation, as: :read, with: CensusEntryPolicy).newest_first.preload(:recorded_by), limit: PAGE_LIMIT)
    new_census_entry = CensusEntry.new(home: @home, recorded_by: current_account)
    @can_create_census_entries = allowed_to?(:manage?, new_census_entry, with: CensusEntryPolicy)
    # The census page's Update form (House Manager or Owner) posts to create, as the New page does.
    @new_census_entry = new_census_entry if @can_create_census_entries
  end

  def new
    authorize! @home, to: :read?, with: HomePolicy
    @census_entry = @home.census_entries.build
    @census_entry.recorded_by = current_account
    authorize! @census_entry, to: :manage?, with: CensusEntryPolicy
  end

  def create
    authorize! @home, to: :read?, with: HomePolicy
    @census_entry = @home.census_entries.build(census_entry_params)
    @census_entry.recorded_by = current_account
    authorize! @census_entry, to: :manage?, with: CensusEntryPolicy
    if @census_entry.save
      redirect_to home_census_entries_path(@home), status: :see_other,
        success: t(".success")
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  def set_home
    @home = authorized_scope(Home.all, type: :active_record_relation, as: :read, with: HomePolicy).preload(:memberships).find(params.expect(:home_id))
  end

  def census_entry_params
    params.expect(census_entry: [:effective_on, :resident_count])
  end
end
