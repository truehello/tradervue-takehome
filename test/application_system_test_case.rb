require "test_helper"

# Chrome sometimes answers "unknown error" instead of "stale element" when a test reads a page that is being
# replaced. Treat it like a stale element, so Capybara looks again until its usual time limit.
module RetryDuringPageChange
  def invalid_element_errors
    super + [ Selenium::WebDriver::Error::UnknownError ]
  end
end
Capybara::Selenium::Driver.prepend RetryDuringPageChange

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1200, 800 ]

  private
    def sign_in(user, password: "password")
      visit "/session/new" unless page.has_current_path?("/session/new", wait: 0)
      fill_in "Email", with: user.email_address
      fill_in "Password", with: password
      click_button "Sign in"
    end

    def sign_in_as(role)
      visit "/session/new"
      click_button "Sign in as #{role}"
      assert_text "(#{role})"
    end
end
