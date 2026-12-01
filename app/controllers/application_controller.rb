class ApplicationController < ActionController::Base
  add_flash_types :success
  include Pagy::Method

  # The web baseline requires modern browser primitives. Hotwire Native is
  # exempt because its supported OS floor predates Rails' modern Safari floor;
  # the native shell supplies navigation while the web remains progressive.
  allow_browser versions: :modern, unless: :hotwire_native_app?
  authorize :user, through: :current_account

  rescue_from ActionPolicy::Unauthorized, with: :deny_access

  private

  def current_account
    rodauth.rails_account if rodauth.logged_in?
  end
  helper_method :current_account

  # The header's home switcher: only homes the person owns or belongs to.
  def switcher_homes
    return [] unless current_account

    @switcher_homes ||= authorized_scope(Home.all, type: :active_record_relation, as: :read, with: HomePolicy)
      .order(:name, :id).limit(SWITCHER_HOMES_LIMIT).to_a
  end
  helper_method :switcher_homes
  SWITCHER_HOMES_LIMIT = 12

  def authenticate
    rodauth.require_account
  end

  def deny_access
    if request.format.html? || request.format.turbo_stream?
      if current_account
        render "errors/forbidden", formats: :html, layout: "application", status: :forbidden
      else
        authenticate
      end
    else
      # Rails sets response formats only after before_action callbacks, so name the request format.
      head :forbidden, content_type: request.format
    end
  end
end
