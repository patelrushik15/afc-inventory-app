class Homes::ShoppingListsController < ApplicationController
  PAGE_LIMIT = 24

  before_action :authenticate
  before_action :set_home
  verify_authorized
  verify_authorized_scoped only: %i[index]

  def index
    authorize! @home, to: :read?, with: HomePolicy
    @pagy, @shopping_lists = pagy(:offset, authorized_scope(@home.shopping_lists, type: :active_record_relation, as: :read, with: ShoppingListPolicy).newest_first, limit: PAGE_LIMIT)
    new_shopping_list = @home.shopping_lists.build
    @can_create_shopping_lists = allowed_to?(:decide?, new_shopping_list, with: ShoppingListPolicy)
  end

  def new
    authorize! @home, to: :read?, with: HomePolicy
    @shopping_list = @home.shopping_lists.build
    authorize! @shopping_list, to: :decide?, with: ShoppingListPolicy
  end

  def create
    authorize! @home, to: :read?, with: HomePolicy
    @shopping_list = @home.shopping_lists.build(shopping_list_params)
    authorize! @shopping_list, to: :decide?, with: ShoppingListPolicy
    if @shopping_list.save
      redirect_to home_shopping_lists_path(@home), status: :see_other,
        success: t(".success")
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  def set_home
    @home = authorized_scope(Home.all, type: :active_record_relation, as: :read, with: HomePolicy).preload(:memberships).find(params.expect(:home_id))
  end

  def shopping_list_params
    params.expect(shopping_list: [:week_of])
  end
end
