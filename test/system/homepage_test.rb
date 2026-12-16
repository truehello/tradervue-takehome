require "application_system_test_case"

class HomepageTest < ApplicationSystemTestCase
  setup do
    sign_in users(:sam)
    assert_text "Signed in as sam@example.com"
  end

  test "shows the service job tracker homepage" do
    visit "/"

    assert_selector "main h1", exact_text: "Service Job Tracker"
  end

  test "opens and closes health check details" do
    visit "/"

    assert_selector "button[aria-expanded='false']", exact_text: "Health check details"
    assert_no_link "Open health check"

    find_button("Health check details").send_keys(:space)
    assert_selector "button[aria-expanded='true']", exact_text: "Health check details"
    assert_link "Open health check", href: "/up"

    click_button "Health check details"
    assert_selector "button[aria-expanded='false']", exact_text: "Health check details"
    assert_no_link "Open health check"
  end
end
