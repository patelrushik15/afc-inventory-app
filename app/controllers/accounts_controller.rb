class AccountsController < ApplicationController
  before_action :authenticate
  before_action :set_account

  def show
  end

  def edit
  end

  def update
    if @account.update(account_params)
      redirect_to account_path, status: :see_other,
        success: t(".success")
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_account
    @account = current_account
  end

  def account_params
    params.expect(user: [:name])
  end
end
