# Production errors go to First Draft monitoring (GlitchTip) through Sentry's SDK once SENTRY_DSN is set. Without it,
# or outside production, the SDK is never initialized: it starts no threads and sends nothing, and its middleware and
# job hooks return at once.
#
# Whether an application reports, and as which environment, comes from its hosting configuration rather than
# Rails.env, because every deployed copy, staging included, runs with RAILS_ENV=production. Set SENTRY_DSN only on the
# copy that should report, and SENTRY_ENVIRONMENT when that copy is not production.
#
# The SDK's data collection defaults send no cookies, request bodies, query strings, user details, or job
# arguments. The hooks below remove the request data that the defaults still send.
if Rails.env.production? && ENV["SENTRY_DSN"].present?
  Sentry.init do |config|
    config.dsn = ENV["SENTRY_DSN"]
    config.environment = ENV["SENTRY_ENVIRONMENT"].presence || "production"
    config.release = ENV["RENDER_GIT_COMMIT"]

    # Only these request headers keep their values; every other header is sent as [Filtered]. The default filters
    # headers named like an address, but Referer carries the previous page's query string, such as a password-reset
    # key, and a proxy can add the client's address under any name.
    request_headers = config.data_collection.http_headers.request
    request_headers.mode = :allow_list
    request_headers.terms = %w[accept content-length content-type cf-ray host user-agent x-request-id]
      .map { /\A#{Regexp.escape(it)}\z/i }

    # An Active Storage path carries a signed blob ID and the file's name.
    storage_path = %r{(/rails/active_storage/).+}

    config.before_send = lambda do |event, hint|
      # A PostgreSQL server error's message can quote rejected input or a rejected row, verbatim and in the
      # server's language, and nothing reliably marks where the input ends: `invalid normalization form: ...` has no
      # quotes, and a quote or newline inside the input defeats them where there are. So no copy of any server
      # error's message in the cause chain is sent: an exception that carries one, its own or inside a wrapper's
      # message as Active Record and a failed migration copy it, keeps only the text before the first. The class
      # names the error, and the SQLSTATE and the names PostgreSQL reports in separate fields are sent in its place.
      server_errors = []
      error = hint[:exception]
      while error
        server_errors << error if error.is_a?(PG::ServerError)
        error = error.cause
      end
      diagnostics = server_errors.filter_map { it.message[/\A.{1,32}/] }
      event.exception&.values&.each do |exception|
        value = exception.value.to_s
        start = diagnostics.filter_map { value.index(it) }.min
        start ||= value.match(/PG::\w+: /)&.end(0)
        exception.value = "#{value[0...start]}[Filtered]" if start
      end
      if (result = server_errors.first&.result)
        event.contexts["postgresql"] = {
          sqlstate: PG::PG_DIAG_SQLSTATE, table: PG::PG_DIAG_TABLE_NAME, column: PG::PG_DIAG_COLUMN_NAME,
          constraint: PG::PG_DIAG_CONSTRAINT_NAME
        }.transform_values { result.error_field(it) }.compact
      end

      # sentry-rails puts a failing channel's subscription parameters and incoming message here; the event keeps the
      # channel and action as its transaction.
      event.contexts&.delete("action_cable")
      # Until a controller names the transaction, it is the request's path.
      event.request.url = event.request.url.sub(storage_path, '\1[Filtered]') if event.request&.url
      event.transaction = event.transaction.sub(storage_path, '\1[Filtered]') if event.transaction
      event
    end

    # One sender thread serves one small process. The default is one per two CPUs that Ruby sees, which in a
    # container can be the host's count.
    config.background_worker_threads = 1
  end

  # Handled reports arrive through Rails.error; failed jobs are captured by sentry-rails' Active Job integration.
  # The web executor's report is skipped because Sentry already captures that failure: its middleware, with the
  # request, or for a failure in middleware above it, its Puma integration. For a failing view, the executor reports
  # the template error's cause, which sentry-rails' own register_error_subscriber would send a second time
  # (https://github.com/getsentry/sentry-ruby/issues/3166).
  require "sentry/rails/error_subscriber"
  Rails.error.subscribe(Class.new(Sentry::Rails::ErrorSubscriber) {
    def report(error, source: nil, **)
      super unless source == "application.action_dispatch"
    end
  }.new)
end
