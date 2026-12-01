source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.3"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use postgresql as the database for Active Record
gem "pg", "~> 1.7"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Bundle and transpile JavaScript [https://github.com/rails/jsbundling-rails]
gem "jsbundling-rails"
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"
gem "turbo-mount", "0.4.5"
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"
# Bundle and process CSS [https://github.com/rails/cssbundling-rails]
gem "cssbundling-rails"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
# gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[windows jruby]

# Error tracking, dormant until ROLLBAR_ACCESS_TOKEN exists.
gem "rollbar"

# Reports production errors to First Draft monitoring (GlitchTip) through
# Sentry's SDK, dormant until SENTRY_DSN exists.
gem "sentry-ruby", "~> 7.3"
gem "sentry-rails", "~> 7.2"

# APM, dormant until SKYLIGHT_AUTHENTICATION exists; production-only.
gem "skylight"

# Catch unsafe DDL before it locks a production table; the
# post-handoff Agent writes migrations against live data.
gem "strong_migrations"

# Paginate every collection (ceiling guardrail: Relations, never Arrays).
gem "pagy"

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Account authentication.
gem "bcrypt", "~> 3.1", require: false
gem "rodauth-rails", "~> 2.2.0"
gem "rodauth-i18n", "~> 0.11.0"
gem "sequel-activerecord_connection", "~> 2.0.0", require: false

# Resend sends production mail through its HTTP API (config/initializers/resend.rb).
gem "resend", "1.19.0"

# Unicode edge trimming for explicitly normalized Fields.
gem "strip_attributes", "2.0.1"

# Policy authorization for admitted protected web surfaces.
gem "action_policy", "~> 0.7.8"

# Deterministic State Machine events on the admitted string column.
gem "aasm", "6.0.0"

group :development, :test do
  gem "rspec-rails", "8.1.0"
  gem "factory_bot_rails", "6.5.1"

  # Report association N+1 queries in development and fail exercised test paths.
  gem "bullet"

  # Loads .env locally so optional keys (see .env.example) are easy to flip on.
  gem "dotenv-rails"

  # erb_lint's HardCodedString linter catches copy that never reaches t(),
  # keeping generated ERB copy in locale files.
  gem "erb_lint", require: false

  # Schema lints in CI: missing FK indexes, extraneous indexes, null-constraint drift.
  gem "active_record_doctor"

  # Blocks real HTTP in tests, so the suite never depends on an external service.
  gem "webmock", require: false

  # StandardRB is the linter of record; plugins ride .standard.yml.
  gem "standard", require: false
  gem "standard-rails", require: false

  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[mri windows], require: "debug/prelude"

  # Audits gems for known security defects (use config/bundler-audit.yml to ignore issues)
  gem "bundler-audit", require: false

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false
end

group :development do
  # Procfile.dev runner. Pin it so bin/dev never mutates the global gemset.
  gem "foreman", "0.90.0"

  # Schema annotations atop models on every migration (agent legibility).
  gem "annotaterb"

  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"
end

group :test do
  gem "shoulda-matchers", "~> 8.0"

  # Every system-test page visit gets an axe-core WCAG audit.
  gem "capybara_accessibility_audit"

  # Assert flat query counts in tests (ceiling guardrail).
  gem "n_plus_one_control"

  # Use system testing [https://guides.rubyonrails.org/testing.html#system-testing]
  gem "capybara"
  gem "selenium-webdriver"
end
