require "sequel/core"

class RodauthMain < Rodauth::Rails::Auth
  ACCOUNT_ID_PATTERN = /\A[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\z/

  configure do
    enable(
      :i18n,
      :create_account,
      :login,
      :logout,
      :remember,
      :change_login,
      :change_password,
      :reset_password,
      :lockout,
      :disallow_common_passwords
    )

    db Sequel.postgres(extensions: :activerecord_connection, keep_reference: false)
    convert_token_id_to_integer? false
    # Email tokens start with a UUIDv7 account ID; reject other IDs before SQL.
    convert_token_id { |id| id if ACCOUNT_ID_PATTERN.match?(id) }

    accounts_table :users
    account_id_column :id
    login_column :email
    account_status_column :account_status
    account_unverified_status_value 1
    account_open_status_value 2
    skip_status_checks? false

    password_hash_table :user_password_hashes
    password_hash_id_column :id
    password_hash_column :password_hash
    account_password_hash_column nil

    reset_password_table :user_password_reset_keys
    reset_password_id_column :id
    reset_password_key_column :key
    reset_password_deadline_column :deadline
    reset_password_email_last_sent_column :email_last_sent

    account_login_failures_table :user_login_failures
    account_login_failures_id_column :id
    account_login_failures_number_column :number

    account_lockouts_table :user_lockouts
    account_lockouts_id_column :id
    account_lockouts_key_column :key
    account_lockouts_deadline_column :deadline
    account_lockouts_email_last_sent_column :email_last_sent

    remember_table :user_remember_keys
    remember_id_column :id
    remember_key_column :key
    remember_deadline_column :deadline
    # Using the app moves this deadline a year out (at most hourly while signed in),
    # so people who keep using the app stay signed in.
    remember_deadline_interval days: 365
    remember_period days: 365
    extend_remember_deadline? true
    remember_route nil
    remember_cookie_options do
      {
        httponly: true,
        secure: request.ssl?,
        same_site: :lax,
        path: "/"
      }
    end

    remembered_session_id do
      cookie = request.cookies[remember_cookie_key]
      id, = cookie.split("_", 2) if cookie
      super() if id && ACCOUNT_ID_PATTERN.match?(id)
    end

    after_login { remember_login }

    # Signup autologin resets the session after Rodauth's account-creation hook,
    # which would drop the renewal timestamp, so a new Account is remembered here.
    create_account_response do
      remember_login if create_account_autologin?
      super()
    end

    before_logout do
      signed_in_account_id = session_value
      remove_remember_key(signed_in_account_id)
    end

    rails_account_model { User }
    rails_controller { RodauthController }
    title_instance_variable :@page_title
    flash_error_key :alert
    login_failed_reset_password_request_form { nil }
    login_notice_flash nil
    logout_notice_flash nil

    already_logged_in { redirect login_redirect }
    login_return_to_requested_location? true

    login_param "email"
    login_label "Email"
    normalize_login { |login| login.to_s.strip.downcase }
    login_maximum_length 254

    change_login_redirect "/account"
    change_password_redirect "/account"
    # A guest finishes these flows on sign-in, where the notice stays
    # visible even when Home requires an account.
    create_account_redirect { logged_in? ? default_redirect : login_path }
    default_post_email_redirect { logged_in? ? default_redirect : login_path }
    reset_password_redirect { login_path }

    reset_password_email_sent_notice_flash "If an account matches this email, you will receive an email with password reset instructions."

    reset_password_email_sent_redirect do
      flash.delete(flash_error_key)
      set_notice_flash reset_password_email_sent_notice_flash
      default_post_email_redirect
    end
    reset_password_email_recently_sent_redirect do
      reset_password_email_sent_redirect
    end
    reset_password_request_view do
      request.post? ? reset_password_email_sent_response : super()
    end

    save_account do
      created = super()
      unless created
        submitted_account = rails_account
        submitted_login = account[login_column]
        # Rodauth rejects replacing the new account mid-route, so only look the login up.
        unless _account_from_login(submitted_login)
          submitted_account.valid?
          registration_errors = {
            "name" => submitted_account.errors.full_messages_for(:name)
          }.reject { |_parameter, messages| messages.empty? }
          if registration_errors.empty?
            registration_errors = {
              "name" => ["Name is invalid"]
            }
          end
          registration_errors.each do |parameter, messages|
            set_field_error(parameter, messages.join(", "))
          end
          error_parameter, error_messages = registration_errors.first
          db.rollback_on_exit
          throw_error_status(
            invalid_field_error_status,
            error_parameter,
            error_messages.join(", ")
          )
        end
      end
      created
    end

    before_reset_password_request_route do
      if request.post?
        actionable = account_from_login(login_param_value) &&
          open_account? &&
          !reset_password_email_recently_sent?
        reset_password_email_sent_response unless actionable
      end
    end

    before_create_account do
      unless raw_param("terms-accepted") == "1"
        throw_error_status(
          invalid_field_error_status,
          "terms-accepted",
          I18n.t("rodauth.create_account.terms.required")
        )
      end

      account[:created_at] = Sequel::CURRENT_TIMESTAMP
      account[:updated_at] = Sequel::CURRENT_TIMESTAMP
      name_present = request.params.key?("name")
      name_raw_value = raw_param("name")
      name_value = param_or_nil("name") if name_raw_value.is_a?(String) && name_raw_value.valid_encoding?
      if name_present && name_value.nil?
        db.rollback_on_exit
        throw_error_status(
          invalid_field_error_status,
          "name",
          "Name is invalid"
        )
      end
      rails_account.name = name_present ? name_value : nil

      unless rails_account.valid?
        registration_errors = {
          "name" => rails_account.errors.full_messages_for(:name)
        }.reject { |_parameter, messages| messages.empty? }
        if registration_errors.empty?
          registration_errors = {
            "name" => ["Name is invalid"]
          }
        end
        registration_errors.each do |parameter, messages|
          set_field_error(parameter, messages.join(", "))
        end
        error_parameter, error_messages = registration_errors.first
        db.rollback_on_exit
        throw_error_status(
          invalid_field_error_status,
          error_parameter,
          error_messages.join(", ")
        )
      end

      account[:name] = rails_account.name
    end
    password_minimum_length 8
    password_maximum_bytes 72
    max_invalid_logins 10

    reset_password_deadline_interval days: 1
    account_lockouts_deadline_interval days: 1
    create_reset_password_email do
      RodauthMailer.reset_password(
        self.class.configuration_name,
        account_id,
        reset_password_key_value
      )
    end
    create_unlock_account_email do
      RodauthMailer.unlock_account(
        self.class.configuration_name,
        account_id,
        unlock_account_key_value
      )
    end
    send_email do |email|
      db.after_commit { email.deliver_now }
    end
  end
end
