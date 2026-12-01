module SystemSpecSupport
  AXE_NAVIGATION_RACE_ERROR = /Cannot read properties of undefined \(reading ['"](?:runPartial|utils)['"]\)/
  TURBO_BUSY_SELECTOR = [
    "html[aria-busy]",
    "form[aria-busy]",
    "turbo-frame[aria-busy]",
    "html[data-turbo-not-loaded]",
    "html[data-turbo-loading]",
    "html[data-turbo-preview]"
  ].join(", ").freeze

  def wait_for_turbo
    return if Capybara.current_driver == :rack_test

    Selenium::WebDriver::Wait.new(
      timeout: Capybara.default_max_wait_time * 3,
      interval: Capybara.default_retry_interval,
      ignore: [
        Selenium::WebDriver::Error::JavascriptError,
        Selenium::WebDriver::Error::StaleElementReferenceError
      ]
    ).until do
      page.driver.browser.execute_script(<<~JS, TURBO_BUSY_SELECTOR)
        return document.readyState === "complete" && !document.querySelector(arguments[0])
      JS
    end
  end

  # Axe can be injected into the document Turbo is replacing. Retry only that
  # known injection race; accessibility failures and unrelated errors still fail.
  def assert_no_accessibility_violations(...)
    wait_for_turbo
    super
  rescue => error
    raise unless error.message.match?(AXE_NAVIGATION_RACE_ERROR)

    wait_for_turbo
    super
  end
end

# A form redirect briefly clears aria-busy before Turbo marks the next visit.
# The application submit/load markers keep that gap covered for every click.
module WaitForTurboBeforeClick
  def click(...)
    unless session.driver.is_a?(Capybara::RackTest::Driver)
      assert_no_ancestor SystemSpecSupport::TURBO_BUSY_SELECTOR, visible: :all
    end

    super
  end
end

Capybara::Node::Element.prepend(WaitForTurboBeforeClick)

# Capybara 3.40.0 ends a Chrome session reset with Storage.clearDataForOrigin
# for origin "*". Chrome 158 rejects that origin, so every example fails in
# teardown and leaves its cookies and storage for the next one
# (https://github.com/teamcapybara/capybara/issues/2865). When Chrome rejects
# it, clear every cookie and the storage of each http(s) origin still in the
# tab's history instead. An origin with no page left there keeps its storage,
# and so does a cross-site frame. Delete this block once Capybara is newer
# than 3.40.0.
if Capybara::VERSION == "3.40.0"
  clear_storage_by_origin = Module.new do
    private

    def execute_cdp(cmd, params = {})
      super
    rescue Selenium::WebDriver::Error::InvalidArgumentError
      raise unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

      super("Network.clearBrowserCookies")
      entries = super("Page.getNavigationHistory").fetch("entries")
      origins = entries.filter_map { |entry| entry.fetch("url")[%r{\Ahttps?://[^/]+}] }
      origins.uniq.each { |origin| super(cmd, params.merge(origin: origin)) }
    end
  end
  Capybara::Selenium::Driver::ChromeDriver.prepend(clear_storage_by_origin)
end

Capybara.disable_animation = true
Capybara.save_path = Rails.root.join("tmp/screenshots")

RSpec.configure do |config|
  config.include SystemSpecSupport, type: :system

  config.before(type: :system) do
    server_host = ENV["CAPYBARA_SERVER_HOST"]
    server_port = ENV["CAPYBARA_SERVER_PORT"]
    raise "CAPYBARA_SERVER_HOST and CAPYBARA_SERVER_PORT must be set together" if server_host.nil? != server_port.nil?

    options = {}
    if server_host
      served_by host: server_host, port: server_port
      options[:browser] = :remote
      options[:url] = "http://#{ENV.fetch("SELENIUM_HOST")}:4444"
    end

    driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1400], options: options
  end
end
