require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1200, 800 ]

  private
    def sign_in(user, password: "password")
      visit "/session/new" unless page.has_current_path?("/session/new", wait: 0)
      fill_in "Email", with: user.email_address
      fill_in "Password", with: password
      click_button "Sign in"
    end
end
