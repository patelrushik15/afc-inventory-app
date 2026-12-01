require "active_support/core_ext/integer/time"
# An application composed without Active Storage loads no framework that
# requires this, and the cache size below needs Integer#megabytes.
require "active_support/core_ext/numeric/bytes"

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Code is not reloaded between requests.
  config.enable_reloading = false

  # Eager load code on boot for better performance and memory savings (ignored by Rake tasks).
  config.eager_load = true

  # A keyless generated app is intentionally silent. Adding the authentication
  # token opts production into the Skylight Railtie and its middleware.
  if ENV["SKYLIGHT_AUTHENTICATION"].blank?
    ENV["SKYLIGHT_ENABLED"] = "false"
    ENV["SKYLIGHT_LOG_FILE"] = File::NULL
    ENV["SKYLIGHT_ALERT_LOG_FILE"] = File::NULL
    config.skylight.environments = []
  end

  # Full error reports are disabled.
  config.consider_all_requests_local = false

  # Turn on fragment caching in view templates.
  config.action_controller.perform_caching = true

  # Cache assets for far-future expiry since they are all digest stamped.
  config.public_file_server.headers = {"cache-control" => "public, max-age=#{1.year.to_i}"}

  # Enable serving of images, stylesheets, and JavaScripts from an asset server.
  # config.asset_host = "http://assets.example.com"

  # Assume all access to the app is happening through a SSL-terminating reverse proxy.
  config.assume_ssl = true

  # Force all access to the app over SSL, use Strict-Transport-Security, and use secure cookies.
  config.force_ssl = true

  # Skip http-to-https redirect for the default health check endpoint.
  # config.ssl_options = { redirect: { exclude: ->(request) { request.path == "/up" } } }

  # Log to $stdout with the current request id as a default log tag.
  config.log_tags = [:request_id]
  config.logger = ActiveSupport::TaggedLogging.logger($stdout)

  # Change to "debug" to log everything (including potentially personally-identifiable information!).
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")

  # Render probes /up every few seconds; keep those probes out of the logs.
  config.silence_healthcheck_path = "/up"

  # Don't log any deprecations.
  config.active_support.report_deprecations = false

  # The free profile is one Puma process, so process memory is the shared cache.
  # A database-backed store would query Neon on every read and rate-limit check,
  # keeping its free compute awake on bot traffic alone. See DEPLOY.md.
  config.cache_store = :memory_store, {size: Integer(ENV.fetch("CACHE_SIZE_MB", "32"), 10).megabytes}

  # Jobs run on threads inside Puma and never poll the database, so Neon can
  # scale to zero while the web service stays awake. Queued work is lost on
  # restart, deploy, or sleep; see DEPLOY.md before relying on a job.
  config.active_job.queue_adapter = :async

  # Production console opens in a rollback-everything sandbox unless --no-sandbox (fat-finger insurance).
  config.sandbox_by_default = true

  # Ignore bad email addresses and do not raise email delivery errors.
  # Set this to true and configure the email server for immediate delivery to raise delivery errors.
  # config.action_mailer.raise_delivery_errors = false

  # Set host to be used by links generated in mailer templates.
  # APP_HOST overrides the onrender.com hostname that Render sets, such as for a custom domain.
  # Without either, the options stay empty and building an emailed link raises a missing-host error.
  config.action_mailer.default_url_options = {host: ENV.fetch("APP_HOST") { ENV["RENDER_EXTERNAL_HOSTNAME"] }}.compact

  # Send mail through Resend's HTTP API. config/initializers/resend.rb reads RESEND_API_KEY when a message is
  # sent, and ApplicationMailer reads MAIL_FROM; see DEPLOY.md.
  config.action_mailer.delivery_method = :resend

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation cannot be found).
  config.i18n.fallbacks = true

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  # Only use :id for inspections in production.
  config.active_record.attributes_for_inspect = [:id]

  # Foundation does not know an application's public domains. Configure Host
  # Authorization and canonical-host behavior when those domains are known.
end
