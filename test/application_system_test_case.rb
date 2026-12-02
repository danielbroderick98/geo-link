require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome,
    screen_size: [ 1400, 1400 ] do |options|
      # CI supplies the pinned browser rather than using the runner's latest Chrome.
      options.binary = ENV["CHROME_BIN"] if ENV["CHROME_BIN"].present?

      if ENV["GITHUB_ACTIONS"] == "true"
        # The downloaded test browser cannot always start its sandbox on Ubuntu runners.
        # These options apply only to the disposable browser used by GitHub tests.
        options.add_argument("--no-sandbox")
        options.add_argument("--disable-dev-shm-usage")
        options.add_argument("--enable-logging")
      end
    end
end
