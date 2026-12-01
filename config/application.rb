require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
# require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
# require "action_mailbox/engine"
# require "action_text/engine"
require "action_view/railtie"
require "action_cable/engine"
# require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module PantryLedger
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks templates])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # The homes are in America/New_York: "today", served times, log dates, and report weeks follow it.
    config.time_zone = "Eastern Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    # Exceptions render through the router: branded 404/422/500 in the app layout.
    config.exceptions_app = routes

    # Render puts Cloudflare in front of every service, so X-Forwarded-For
    # arrives as "client, cloudflare-edge" from a private Render hop. Rails
    # trusts only private hops by default and would take the Cloudflare edge
    # for the client. Trusting Cloudflare's published ranges makes
    # request.remote_ip the real client and ignores anything a client prepends,
    # except through a Cloudflare Worker (see DEPLOY.md).
    # config/cloudflare_ips.txt is https://www.cloudflare.com/ips-v4/ and
    # /ips-v6/, unchanged from 2023-12 to 2026-09; an edge range missing from it
    # makes the clients behind that edge share one address.
    config.action_dispatch.trusted_proxies = ActionDispatch::RemoteIp::TRUSTED_PROXIES +
      File.readlines(File.expand_path("cloudflare_ips.txt", __dir__), chomp: true).map { IPAddr.new(it) }

    # Cloudflare and Render set neither header, so here they only ever come from
    # the client. A value that disagrees with X-Forwarded-For makes RemoteIp raise
    # above ShowExceptions: a bare 500 and an uncaught report (rails/rails#46003).
    # Do not turn off ip_spoofing_check instead. Rack prefers Forwarded, so
    # remote_ip, rate_limit's default key, would become whatever the client sent.
    config.middleware.insert_before ActionDispatch::RemoteIp, Rack::Config do |env|
      env.delete("HTTP_CLIENT_IP")
      env.delete("HTTP_FORWARDED")
    end

    # RSpec and FactoryBot own ordinary model and scaffold continuation.
    config.generators do |g|
      g.orm :active_record, primary_key_type: :uuid
      g.test_framework :rspec, view_specs: false, helper_specs: false, routing_specs: false
      g.fixture_replacement :factory_bot, dir: "spec/factories"
      g.helper false
      g.assets false
    end
  end
end
