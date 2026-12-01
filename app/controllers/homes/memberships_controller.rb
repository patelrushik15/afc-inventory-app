class Homes::MembershipsController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate
  before_action :set_home
  verify_authorized
  verify_authorized_scoped only: %i[index]

  def index
    authorize! @home, to: :read?, with: HomePolicy
    @pagy, @memberships = pagy(:offset, authorized_scope(@home.memberships, type: :active_record_relation, as: :read, with: MembershipPolicy).order(:id).preload(:user), limit: PAGE_LIMIT)
    new_membership = @home.memberships.build
    @can_create_memberships = allowed_to?(:manage?, new_membership, with: MembershipPolicy)
  end

  def new
    authorize! @home, to: :read?, with: HomePolicy
    @membership = @home.memberships.build
    authorize! @membership, to: :manage?, with: MembershipPolicy
  end

  def create
    authorize! @home, to: :read?, with: HomePolicy
    @membership = @home.memberships.build(membership_params)
    @membership.user = User.find_by(email: membership_params[:user_email].to_s.strip.downcase) if membership_params[:user_email].present?
    authorize! @membership, to: :manage?, with: MembershipPolicy
    if @membership.save
      redirect_to home_memberships_path(@home), status: :see_other,
        success: t(".success")
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  def set_home
    @home = authorized_scope(Home.all, type: :active_record_relation, as: :read, with: HomePolicy).preload(:memberships).find(params.expect(:home_id))
  end

  def membership_params
    params.expect(membership: [:user_email, :role])
  end
end
