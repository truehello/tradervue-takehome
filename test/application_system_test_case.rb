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
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1200, 800 ] do |options|
    # Chrome warns about typed passwords found in known breaches, such as "password". The warning covers the page
    # and swallows the next click, at a moment that depends on the computer's speed.
    options.add_preference("profile.password_manager_leak_detection", false)
  end

  private
    def sign_in(user, password: "password")
      visit "/session/new" unless page.has_current_path?("/session/new", wait: 0)
      fill_in "Work email", with: user.email_address
      fill_in "Password", with: password
      click_button "Sign in"
    end

    def sign_in_as(role)
      visit "/session/new"
      click_button role.humanize
      assert_signed_in_as DemoLogin.find_user(role)
    end

    def assert_signed_in_as(user)
      assert_selector "header summary", text: /#{user.name}\s+#{user.role.humanize}/
    end

    # Signing out is inside the account menu.
    def sign_out
      find("header summary").click
      click_button "Sign out"
    end

    def open_page(name)
      within("nav") { click_link name }
    end
end
