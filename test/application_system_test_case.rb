require "open3"
require "timeout"
require "test_helper"

# Chrome 158+ rejects the wildcard origin that Capybara 3.40 passes to
# Storage.clearDataForOrigin when resetting a session. Cookies and storage for
# the visited origin are cleared before the page navigates to about:blank, so
# skipping this last CDP call only loses nothing for the tests.
module CapybaraWildcardOriginFallback
  def reset!
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError => e
    raise unless e.message.include?("is not a valid URL")
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraWildcardOriginFallback)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  def self.sanitize_broken_chromedriver!
    path_entries = ENV.fetch("PATH", "").split(File::PATH_SEPARATOR)
    chromedriver = path_entries
      .map { |entry| File.join(entry, "chromedriver") }
      .find { |candidate| File.executable?(candidate) && !File.directory?(candidate) }

    return unless chromedriver

    output = Timeout.timeout(5) { Open3.capture2e(chromedriver, "--version").first }
    return if output.include?("ChromeDriver")

    broken_dir = File.dirname(chromedriver)
    ENV["PATH"] = path_entries.reject { |entry| entry == broken_dir }.join(File::PATH_SEPARATOR)
  rescue StandardError
    broken_dir = File.dirname(chromedriver) if chromedriver
    return unless broken_dir

    ENV["PATH"] = path_entries.reject { |entry| entry == broken_dir }.join(File::PATH_SEPARATOR)
  end

  sanitize_broken_chromedriver!
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]
end
