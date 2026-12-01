class MembershipsController < ApplicationController
  before_action :authenticate
  before_action :set_membership, only: %i[edit update destroy]
  verify_authorized

  def show
    @membership = authorized_scope(Membership.all, type: :active_record_relation, as: :read, with: MembershipPolicy).preload({home: :memberships}, :user).find(params.expect(:id))
    authorize! @membership, to: :read?, with: MembershipPolicy
  end

  def edit
    authorize! @membership, to: :manage?, with: MembershipPolicy
  end

  def update
    authorize! @membership, to: :manage?, with: MembershipPolicy
    if @membership.update(membership_params)
      redirect_to membership_path(@membership), status: :see_other,
        success: t(".success")
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    authorize! @membership, to: :destroy?, with: MembershipPolicy
    destination = allowed_to?(:read?, @membership.home, with: HomePolicy) ? home_path(@membership.home) : root_path
    @membership.destroy!
    redirect_to destination, status: :see_other,
      success: t(".success")
  end

  private

  def set_membership
    @membership = authorized_scope(Membership.all, type: :active_record_relation, as: :manage, with: MembershipPolicy).preload(:home).find(params.expect(:id))
  end

  def membership_params
    params.expect(membership: [:role])
  end
end
