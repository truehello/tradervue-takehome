require "application_system_test_case"

class TechnicianTest < ApplicationSystemTestCase
  setup { page.current_window.resize_to(390, 844) }
  teardown { page.current_window.resize_to(1200, 800) }

  test "works through a visit on a phone and leaves it needing a return" do
    create_visit on: Date.current
    sign_in_as "technician"
    click_link "My visits"
    click_link "Leaking kitchen tap"
    assert_no_sideways_scrolling

    click_button "Start visit"
    assert_text "Visit started."
    fill_in "Notes", with: "Needs a new cartridge"
    click_button "Finish visit"
    assert_selector "[role=alert]", text: "Outcome must be chosen"
    assert_field "Notes", with: "Needs a new cartridge"

    choose "The job needs another visit"
    click_button "Finish visit"
    assert_text "The office will book a return visit."
    assert_selector "#today li", text: "Completed, return visit needed"
  end

  test "opening a coworker's visit shows nothing about it" do
    coworkers_visit = create_visit technician: users(:priya), on: Date.current
    sign_in_as "technician"

    visit "/my-visits/#{coworkers_visit.id}"

    assert_selector "h1", exact_text: "We couldn't find that page"
    assert_no_text "12 Example Street"
  end

  private
    def assert_no_sideways_scrolling
      assert_operator page.evaluate_script("document.documentElement.scrollWidth"), :<=, page.evaluate_script("window.innerWidth")
    end
end
