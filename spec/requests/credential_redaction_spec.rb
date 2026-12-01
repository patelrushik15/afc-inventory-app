require "rails_helper"

RSpec.describe "Credential redaction", type: :request do
  around do |example|
    original_notifier = Rollbar.notifier
    original_root_notifier = Rollbar.root_notifier
    Rollbar.notifier = Rollbar::Notifier.new(original_notifier)
    Rollbar.root_notifier = Rollbar.notifier
    Rollbar.configure do |config|
      config.enabled = true
      config.access_token = "test-server-token"
      config.use_async = false
    end
    example.run
  ensure
    Rollbar.notifier = original_notifier
    Rollbar.root_notifier = original_root_notifier
  end

  it "excludes credentials from error reports while retaining ordinary request context" do
    payloads = []
    stub_request(:post, "https://api.rollbar.com/api/1/item/").to_return do |request|
      payloads << JSON.parse(request.body)
      {status: 200, body: '{"err":0,"result":{"id":1}}', headers: {"Content-Type" => "application/json"}}
    end
    credentials = {
      email: "private-person@example.org", password: "private-password",
      key: "private-link-key", token: "private-token", authenticity_token: "private-form-token"
    }

    with_routing do |routes|
      routes.draw { get "/credential-redaction", to: ->(_env) { raise "request failure" } }
      cookies[Rails.application.config.session_options.fetch(:key)] = "private-session-cookie"
      cookies[RodauthApp.rodauth.allocate.remember_cookie_key] = "private-remember-cookie"
      expect {
        get "/credential-redaction", params: credentials.merge(source: "support"),
          headers: {"X-CSRF-Token" => "private-header-token"}
      }.to raise_error(RuntimeError, "request failure")
    end

    expect(payloads.size).to eq(1)
    request = payloads.sole.fetch("data").fetch("request")
    expect(request.fetch("GET").fetch("source")).to eq("support")
    expect(request.fetch("GET").keys).to include(*credentials.keys.map(&:to_s))
    expect(request.fetch("cookies")).to have_key(Rails.application.config.session_options.fetch(:key))
    expect(request.fetch("cookies")).to have_key(RodauthApp.rodauth.allocate.remember_cookie_key)
    expect(request.fetch("headers")).to have_key("X-Csrf-Token")
    expect(request.fetch("method")).to eq("GET")
    expect(payloads.to_json).not_to include("private-")
  end
end
