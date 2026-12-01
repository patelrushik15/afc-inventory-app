# Recipe import from a link: paste a URL (new) → the server fetches it and shows the Review imported recipe form
# (review; its Add and Remove buttons post back to review without fetching again) → Save (create). Nothing is saved
# before Save, which follows the generated recipe create's rules: from a home, a home version (Cooks, House
# Managers, and the Owner); otherwise a shared recipe in the Owner's library (RecipePolicy#manage?).
class RecipeImportsController < ApplicationController
  CATALOG_LIMIT = 500

  before_action :authenticate
  before_action :set_home
  verify_authorized
  before_action :authorize_import
  rate_limit to: 20, within: 1.minute, only: :review, with: -> { redirect_to new_import_path, alert: t("recipe_imports.rate_limited"), status: :see_other }

  def new
    @url = params[:url].to_s
  end

  def review
    # The review form's Remove and Add buttons revise the submitted rows; nothing is fetched or saved.
    if params.key?(:remove) || params.key?(:add)
      @import = submitted_import
      @import.remove_row(Integer(params[:remove], 10)) if params[:remove].to_s.match?(/\A\d+\z/)
      if params[:add].present? && import_params[:add_supply_item_id].present?
        @import.add_row(supply_item_id: import_params[:add_supply_item_id], quantity: import_params[:add_quantity])
      end
      load_options
      return render(:review)
    end

    @url = params[:url].to_s
    page = RecipeImport::Fetcher.new.fetch(@url)
    draft = RecipeImport::Parser.parse(page.body)
    if draft.nil?
      @error = t("recipe_imports.errors.no_recipe")
      return render(:new, status: :unprocessable_content)
    end

    @import = RecipeImport.from_draft(draft, source_url: @url, catalog:, home: @home, created_by: current_account)
    load_options
    render :review
  rescue RecipeImport::Fetcher::Error => error
    @error = t("recipe_imports.errors.#{error.reason}")
    render :new, status: :unprocessable_content
  end

  def create
    @import = submitted_import
    if @import.save
      redirect_to recipe_path(@import.recipe), status: :see_other, success: t(".success", name: @import.recipe.name)
    else
      load_options
      render :review, status: :unprocessable_content
    end
  end

  private

  def set_home
    return if params[:home_id].blank?

    @home = authorized_scope(Home.all, type: :active_record_relation, as: :read, with: HomePolicy).preload(:memberships).find(params.expect(:home_id))
  end

  # The same checks as creating the recipe by hand: a home version for the home's cooks, house managers, and owner;
  # a shared recipe for an Owner.
  def authorize_import
    authorize! @home, to: :read?, with: HomePolicy if @home
    @new_recipe = Recipe.new(home: @home, created_by: current_account)
    authorize! @new_recipe, to: :manage?, with: RecipePolicy
    authorize! @new_recipe.ingredients.build, to: :manage?, with: RecipeIngredientPolicy
  end

  # Supply items an imported recipe may use: the home owner's catalog (or the Owner's own), as this person may read it.
  def catalog
    authorized_scope(SupplyItem.all, type: :active_record_relation, as: :read, with: SupplyItemPolicy)
      .where(owner_id: @home ? @home.owner_id : current_account.id).order(:name, :id).limit(CATALOG_LIMIT)
  end

  def import_params
    @import_params ||= params.fetch(:recipe_import, {}).permit(:name, :servings, :meal_type, :instructions, :source_url,
      :add_supply_item_id, :add_quantity, rows: [:source_text, :quantity, :unit, :supply_item_id])
  end

  def submitted_import
    rows = import_params[:rows] || []
    rows = rows.values if rows.respond_to?(:values) && !rows.is_a?(Array)
    RecipeImport.new(**import_params.slice(:name, :servings, :meal_type, :instructions, :source_url).to_h.symbolize_keys,
      rows: rows.map(&:to_h), catalog:, home: @home, created_by: current_account)
  end

  def load_options
    @supply_item_options = catalog.pluck(:name, :id)
  end

  def new_import_path
    @home ? new_home_recipe_import_path(@home) : new_recipe_import_path
  end
  helper_method :new_import_path

  def import_form_path(action = nil)
    case action
    when :review then @home ? review_home_recipe_import_path(@home) : review_recipe_import_path
    else @home ? home_recipe_import_path(@home) : recipe_import_path
    end
  end
  helper_method :import_form_path

  def recipes_index_path
    @home ? home_recipes_path(@home) : recipes_path
  end
  helper_method :recipes_index_path
end
