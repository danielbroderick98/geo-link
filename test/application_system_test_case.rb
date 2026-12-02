require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome,
    screen_size: [ 1400, 1400 ] do |options|
      # CI supplies the pinned browser rather than using the runner's latest Chrome.
      options.binary = ENV["CHROME_BIN"] if ENV["CHROME_BIN"].present?
    end
end
