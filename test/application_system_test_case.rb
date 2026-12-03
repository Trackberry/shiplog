require "test_helper"

# Capybara 3.40.0 ends ChromeDriver#reset! with CDP Storage.clearDataForOrigin for the origin "*",
# which Chrome 158 rejects ("* is not a valid URL"), so every system test errored in its teardown.
# This mirrors the upstream fix (teamcapybara/capybara#2868, merged but not released): when "*" is
# rejected, clear every cookie, then the local storage of the page that was open before the reset.
# Delete it once a Capybara release after 3.40.0 is in Gemfile.lock.
if Gem.loaded_specs.fetch("capybara").version <= Gem::Version.new("3.40.0")
  Capybara::Selenium::Driver::ChromeDriver.prepend(Module.new do
    def reset!
      @origin_before_reset = origin_before_reset if @browser
      super
    ensure
      @origin_before_reset = nil
    end

    private

    def origin_before_reset
      origin = Addressable::URI.parse(current_url)&.origin
      origin if origin&.start_with?("http")
    rescue Selenium::WebDriver::Error::WebDriverError
      nil
    end

    def execute_cdp(cmd, params = {})
      super
    rescue Selenium::WebDriver::Error::InvalidArgumentError
      raise unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

      super("Network.clearBrowserCookies")
      if @origin_before_reset && params[:storageTypes].to_s.include?("local_storage")
        super(cmd, origin: @origin_before_reset, storageTypes: "local_storage")
      end
    end
  end)
end

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1280, 900 ]

  # Selenium talks to chromedriver and the app server over localhost; GitHub stays blocked.
  setup { WebMock.disable_net_connect!(allow_localhost: true) }
  # As in integration tests: the dummy app stands in for a host that guards the admin mount.
  setup { Shiplog.config.authorize_admin = ->(_controller) { true } }
  teardown { WebMock.disable_net_connect! }
end
