require "application_system_test_case"

class OfficeBookingTest < ApplicationSystemTestCase
  test "two office staff try for the same technician, and the second sees the conflict" do
    open_booking_form "Leaking kitchen tap"
    using_session("second office worker") do
      open_booking_form "No hot water"
      choose_visit from: "11:30 a.m.", to: "12:30 p.m."
    end

    book from: "10:00 a.m.", to: "12:00 p.m."
    assert_text "Visit booked. Call Ana Demo at 250-555-0101"
    assert_selector "#visits li", text: "10:00 a.m. to 12:00 p.m."

    using_session("second office worker") do
      click_button "Save visit"
      assert_selector "[role=alert]", text: "Sam is already booked during that time."
      assert_select "Technician", selected: "Sam"
      assert_select "Start time", selected: "Choose a start time"
      assert_equal "12:00 p.m.", offered("Start time").find { it.end_with?("p.m.") }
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

  test "timeline cards emphasize the service address and align the status pill on the left" do
    appointment = create_visit
    sign_in_as "office"
    visit "/schedule?date=#{Date.tomorrow.iso8601}"

    job = appointment.job
    card = find("#day-board a[href='/jobs/#{job.id}']")
    address = card.find("span", exact_text: job.address)
    customer = card.find("span", exact_text: job.customer.name)
    pill = card.find(".rounded-full")

    assert_in_delta 1, address.style("font-size").fetch("font-size").to_f - customer.style("font-size").fetch("font-size").to_f
    refute_equal customer.style("color"), address.style("color")
    assert_in_delta address.native.rect.x, pill.native.rect.x, 1
  end

  test "switches the schedule to a list, keeps it when the day changes, and fits a phone" do
    create_visit
    sign_in_as "office"
    click_link "List"
    assert_text "No visits booked for this day"

    find("a[aria-label='Next day']").click
    within("#day-list") { assert_text "Leaking kitchen tap" }
    page.current_window.resize_to(390, 844)
    assert_operator page.evaluate_script("document.documentElement.scrollWidth"), :<=, page.evaluate_script("window.innerWidth")

    click_link "Timeline"
    within("#day-board") { assert_text "Leaking kitchen tap" }
  ensure
    page.current_window.resize_to(1200, 800)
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

  test "canceling from an old page asks the office to confirm the current appointment" do
    create_visit
    coworker = User.create!(name: "Theo", email_address: "theo@example.com", role: :office, password: "password")
    job_path = "/jobs/#{jobs(:tap).id}"
    sign_in_as "office"
    visit job_path
    assert_selector "#visits li", text: "10:00 a.m. to 12:00 p.m."

    using_session("second office worker") do
      sign_in coworker
      assert_signed_in_as coworker
      visit job_path
      visit find_link("Reschedule")[:href]
      assert_selector "h1", exact_text: "Reschedule visit"
      select "Priya", from: "Technician"
      select "2:00 p.m.", from: "Start time"
      click_button "Save visit"
      assert_selector "#visits li", text: /2:00 p\.m\. to 4:00 p\.m\..*Priya/m
    end

    accept_confirm { click_button "Cancel visit" }

    assert_selector "[role=alert]", text: "Review the current appointment before canceling."
    assert_selector "#visits li", text: /2:00 p\.m\. to 4:00 p\.m\..*Priya.*Scheduled/m
    accept_confirm(/Cancel Priya's visit.*2:00 p\.m\. to 4:00 p\.m\./) { click_button "Cancel visit" }

    assert_selector "#visits li", text: "Canceled"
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

  test "books a new job and its visit on one page, and a conflict keeps everything typed" do
    sign_in_as "office"
    click_link "Book job"
    assert_selector "h1", exact_text: "Book job"

    select "Ana Demo", from: "Customer"
    fill_in "Service address", with: "5 Test Road"
    fill_in "Service", with: "Blocked drain", exact: true
    choose_visit from: "11:00 a.m."
    create_visit job: jobs(:heater), from: "10:00", to: "12:00"
    click_button "Save job"

    assert_selector "[role=alert]", text: "Sam is already booked during that time."
    assert_select "Customer", selected: "Ana Demo"
    assert_field "Service", with: "Blocked drain", exact: true
    within("#day-board") { assert_text "No hot water" }

    book from: "1:00 p.m.", button: "Save job"
    assert_text "Job booked. Call Ana Demo at 250-555-0101"
    assert_selector "h1", exact_text: "Blocked drain"
    assert_selector "#visits li", text: "1:00 p.m. to 3:00 p.m."
  end

  test "choosing a customer fills in their address, but never replaces one that was typed" do
    sign_in_as "office"
    click_link "Book job"

    select "Ana Demo", from: "Customer"
    assert_field "Service address", with: "12 Example Street, Victoria, BC"
    select "Ben Sample", from: "Customer"
    assert_field "Service address", with: "34 Sample Avenue, Saanich, BC"

    fill_in "Service address", with: "77 Rental Road, Langford, BC"
    select "Ana Demo", from: "Customer"
    assert_field "Service address", with: "77 Rental Road, Langford, BC"
  end

  test "the booking date field stops dates beyond one year" do
    last_date = Date.current.next_year
    sign_in_as "office"
    click_link "Book job"
    assert_selector "h1", exact_text: "Book job"
    select "Ana Demo", from: "Customer"
    fill_in "Service", with: "Blocked drain", exact: true
    select "Sam", from: "Technician"

    date = find_field("Date")
    assert_equal last_date.iso8601, date[:max]
    find_field("Technician").send_keys :tab
    assert_equal date[:id], page.active_element[:id]
    assert_not_equal "none", date.style("outline-style")["outline-style"]

    fill_in "Date", with: last_date + 1
    assert_selector "input[type=date]:out-of-range"
    assert_select "Start time", selected: "No times available on this day"
    click_button "Save job"
    assert_equal date[:id], page.active_element[:id]

    fill_in "Date", with: last_date
    select "10:00 a.m.", from: "Start time"
    click_button "Save job"
    assert_text "Job booked."
  end

  test "choosing a start time suggests two hours, then keeps the chosen length" do
    open_booking_form "Leaking kitchen tap"
    fill_in "Date", with: Date.tomorrow

    select "9:00 a.m.", from: "Start time"
    assert_select "End time", selected: "11:00 a.m."
    select "10:00 a.m.", from: "End time"
    select "2:30 p.m.", from: "Start time"
    assert_select "End time", selected: "3:30 p.m."

    select "6:00 p.m.", from: "Start time"
    assert_select "End time", selected: "7:00 p.m."
  end

  test "only offers times that can still be booked, in Victoria time" do
    page.driver.browser.execute_cdp("Emulation.setTimezoneOverride", timezoneId: "Asia/Tokyo")
    travel_to Time.zone.local(2026, 12, 16, 11, 5) do
      open_form_at_current_time "Book visit for Leaking kitchen tap"

      assert_equal [ "11:30 a.m.", "6:00 p.m." ], offered("Start time").values_at(0, -1)
      assert_equal [ "12:30 p.m.", "7:00 p.m." ], offered("End time").values_at(0, -1)

      select "3:00 p.m.", from: "Start time"
      assert_select "End time", selected: "5:00 p.m."
      assert_equal [ "4:00 p.m.", "7:00 p.m." ], offered("End time").values_at(0, -1)

      fill_in "Date", with: Date.tomorrow
      assert_equal [ "7:00 a.m.", "6:00 p.m." ], offered("Start time").values_at(0, -1)
      assert_select "Start time", selected: "3:00 p.m."
      assert_select "End time", selected: "5:00 p.m."

      select "9:00 a.m.", from: "Start time"
      fill_in "Date", with: Date.current
      assert_select "Start time", selected: "Choose a start time"
      assert_select "End time", selected: "Choose an end time"
      assert_equal "11:30 a.m.", offered("Start time").first
    end
  ensure
    page.driver.browser.execute_cdp("Emulation.setTimezoneOverride", timezoneId: "")
  end

  test "rescheduling a missed visit asks for a new date, then keeps its length" do
    travel_to Time.zone.local(2026, 12, 16, 11, 5) do
      create_visit on: Date.yesterday, from: "8:00", to: "11:00"
      sign_in_as "office"
      set_browser_clock
      open_page "Customers"
      click_link "Ana Demo"
      click_link "Leaking kitchen tap"
      click_link "Reschedule"

      assert_select "Start time", selected: "No times available on this day"
      assert_empty offered("Start time")

      click_link "Back to job"
      assert_selector "h1", exact_text: "Leaking kitchen tap"
      page.go_back
      assert_selector "h1", exact_text: "Reschedule visit"
      assert_select "Start time", selected: "No times available on this day"

      fill_in "Date", with: Date.tomorrow
      assert_select "Start time", selected: "Choose a start time"
      assert_equal [ "7:00 a.m.", "6:00 p.m." ], offered("Start time").values_at(0, -1)
      select "9:00 a.m.", from: "Start time"
      assert_select "End time", selected: "12:00 p.m."
    end
  end

  test "only offers times when the chosen technician is free" do
    tomorrow = WeeklySchedule.day_for(Date.tomorrow)
    users(:sam).update!(weekly_hours: { tomorrow => { start: "09:00", end: "17:00" } })
    create_visit job: jobs(:heater), from: "11:00", to: "12:00"
    open_booking_form "Leaking kitchen tap"
    fill_in "Date", with: Date.tomorrow
    select "8:00 a.m.", from: "Start time"

    select "Sam", from: "Technician"
    assert_select "Start time", selected: "Choose a start time"
    assert_equal [ "9:00 a.m.", "9:30 a.m.", "10:00 a.m.", "12:00 p.m." ], offered("Start time").first(4)
    assert_equal "4:00 p.m.", offered("Start time").last

    select "9:30 a.m.", from: "Start time"
    assert_select "End time", selected: "11:00 a.m."
    assert_equal [ "10:30 a.m.", "11:00 a.m." ], offered("End time")

    select "Priya", from: "Technician"
    assert_select "End time", with_options: [ "7:00 p.m." ]
    assert_select "Start time", selected: "9:30 a.m."

    select "Sam", from: "Technician"
    fill_in "Date", with: Date.tomorrow + 1
    assert_select "Start time", selected: "No times available on this day"
  end

  test "if availability can't be loaded, company hours are offered and the server still refuses a taken time" do
    create_visit job: jobs(:heater), from: "10:00", to: "12:00"
    open_booking_form "Leaking kitchen tap"
    page.execute_script("const load = fetch; window.fetch = (url, ...rest) => String(url).includes('/availability') ? Promise.reject(new Error('offline')) : load(url, ...rest)")

    book from: "11:00 a.m."

    assert_selector "[role=alert]", text: "Sam is already booked during that time."
  end

  test "rescheduling still offers the visit's own time" do
    create_visit from: "10:00", to: "12:00"
    create_visit job: jobs(:heater), from: "13:00", to: "14:00"
    sign_in_as "office"
    visit "/jobs/#{jobs(:tap).id}"
    click_link "Reschedule"

    assert_select "End time", selected: "12:00 p.m.", options: [ "Choose an end time", "11:00 a.m.", "11:30 a.m.", "12:00 p.m.", "12:30 p.m.", "1:00 p.m." ]
    assert_select "Start time", selected: "10:00 a.m."
  end

  test "schedule later hides the visit fields and puts the job in the unscheduled list" do
    sign_in_as "office"
    click_link "Book job"
    select "Ana Demo", from: "Customer"
    fill_in "Service address", with: "5 Test Road"
    fill_in "Service", with: "Blocked drain", exact: true
    check "Schedule later"
    assert_no_field "Technician"
    assert_no_selector "#day-board"
    uncheck "Schedule later"
    assert_field "Technician"
    check "Schedule later"
    click_button "Save job"

    assert_text "Job saved."
    open_page "Schedule"
    within("#queue") { assert_text "Blocked drain" }
  end

  test "adds a customer and a job with the keyboard" do
    sign_in_as "office"
    open_page "Customers"
    find_link("Add customer").send_keys :enter
    assert_selector "h1", exact_text: "Add customer"
    find_field("First name").send_keys "Cleo", :tab, "Test", :tab, "250-555-0199", :tab, "5 Test Road", :tab, "Sidney", :tab
    assert_select "Province", selected: "British Columbia"
    page.active_element.send_keys :tab, :tab, :enter

    assert_selector "h1", exact_text: "Cleo Test"
    find_link("Book job").send_keys :enter
    assert_select "Customer", selected: "Cleo Test"
    assert_field "Service address", with: "5 Test Road, Sidney, BC"
    find_field("Service", exact: true).send_keys "Blocked drain", :tab, "Slow sink", :tab
    assert_equal "schedule_later", page.active_element[:id]
    page.active_element.send_keys :space, :tab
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

    def open_form_at_current_time(link)
      sign_in_as "office"
      set_browser_clock
      click_link link
      assert_selector "h1", exact_text: "Book a visit"
    end

    # travel_to only changes the server's clock. Turbo keeps this override while following links.
    def set_browser_clock
      page.execute_script("Date.now = () => #{Time.current.to_i * 1000}")
    end

    # The times in a list, without its "Choose…" prompt.
    def offered(label)
      find_field(label).all("option").reject { it.value.empty? }.map(&:text)
    end

    def book(button: "Save visit", **times)
      choose_visit(**times)
      click_button button
    end

    def choose_visit(from:, to: nil)
      select "Sam", from: "Technician"
      fill_in "Date", with: Date.tomorrow
      select from, from: "Start time"
      select to, from: "End time" if to
    end
end
