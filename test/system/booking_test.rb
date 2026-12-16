require "application_system_test_case"

class OfficeBookingTest < ApplicationSystemTestCase
  test "two office staff try for the same technician, and the second sees the conflict" do
    open_booking_form "Leaking kitchen tap"
    using_session("second office worker") { open_booking_form "No hot water" }

    book from: "10:00 a.m.", length: "2 hours"
    assert_text "Visit booked. Call Ana Demo at 250-555-0101"
    assert_selector "#visits li", text: "10:00 a.m. to 12:00 p.m."

    using_session("second office worker") do
      book from: "11:30 a.m.", length: "1 hour"
      assert_selector "[role=alert]", text: "Sam is already booked during that time."
      assert_select "Start time", selected: "11:30 a.m."
      within("#day-board") { assert_text "Leaking kitchen tap" }

      open_page "Schedule"
      within("#queue") do
        assert_text "No hot water"
        assert_no_text "Leaking kitchen tap"
      end
    end
  end

  test "changing the date shows that day's visits under the form" do
    create_visit job: jobs(:heater), on: Date.tomorrow + 1
    open_booking_form "Leaking kitchen tap"
    within("#day-board") { assert_text "0 visits", minimum: 2 }

    fill_in "Date", with: Date.tomorrow + 1

    within("#day-board") { assert_text "No hot water" }
  end

  test "reschedules and then cancels a visit, keeping it in the history" do
    create_visit
    sign_in_as "office"
    visit "/jobs/#{jobs(:tap).id}"

    click_link "Reschedule"
    select "2:00 p.m.", from: "Start time"
    click_button "Save visit"
    assert_selector "#visits li", text: "2:00 p.m. to 4:00 p.m."

    dismiss_confirm { click_button "Cancel visit" }
    assert_selector "#visits li", text: "Scheduled"
    accept_confirm { click_button "Cancel visit" }

    assert_text "Visit canceled."
    assert_selector "#visits li", text: "Canceled"
    assert_link "Book visit"
  end

  test "closes a job the customer no longer wants, once a reason is given" do
    sign_in_as "office"
    visit "/jobs/#{jobs(:tap).id}"
    click_link "Close job"
    assert_selector "h1", exact_text: "Close job"

    # Spaces get past the browser's required check, so this is the server's answer.
    fill_in "Reason", with: "   "
    click_button "Close job"
    assert_selector "[role=alert]", text: "Reason can't be blank"

    fill_in "Reason", with: "Customer hired someone else"
    click_button "Close job"

    assert_text "Job closed."
    assert_text "Closed without finishing"
    assert_text "Customer hired someone else"
    assert_no_link "Book visit"
    open_page "Schedule"
    within("#queue") { assert_no_text "Leaking kitchen tap" }
  end

  test "adds a customer and a job with the keyboard" do
    sign_in_as "office"
    open_page "Customers"
    find_link("Add customer").send_keys :enter
    assert_selector "h1", exact_text: "Add customer"
    find_field("Name").send_keys "Cleo Test", :tab, "250-555-0199", :enter

    assert_selector "h1", exact_text: "Cleo Test"
    find_link("Add job").send_keys :enter
    find_field("What needs doing").send_keys "Blocked drain", :tab, "5 Test Road", :tab, "Slow sink", :tab
    assert_equal "Cancel", page.active_element.text
    page.active_element.send_keys :tab
    assert_equal "Save job", page.active_element.value
    assert_not_equal "none", page.active_element.style("outline-style")["outline-style"]
    page.active_element.send_keys :enter

    assert_selector "h1", exact_text: "Blocked drain"
    assert_text "Open, not booked"
  end

  private
    def open_booking_form(title)
      sign_in_as "office"
      open_page "Schedule"
      click_link "Book visit for #{title}"
      assert_selector "h1", exact_text: "Book a visit"
    end

    def book(from:, length:)
      select "Sam", from: "Technician"
      fill_in "Date", with: Date.tomorrow
      select from, from: "Start time"
      select length, from: "Length"
      click_button "Save visit"
    end
end
