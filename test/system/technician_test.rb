require "application_system_test_case"

class TechnicianTest < ApplicationSystemTestCase
  setup { page.current_window.resize_to(390, 844) }
  teardown { page.current_window.resize_to(1200, 800) }

  test "works through a visit on a phone and leaves it needing a return" do
    create_visit on: Date.current
    sign_in_as "technician"
    open_page "Jobs"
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
    assert_selector "#jobs li", text: "Completed, return visit needed"
  end

  test "shows the next job first and lets the technician choose one day at a time" do
    travel_to Time.zone.local(2026, 12, 16, 11) do
      completed = create_visit on: Date.current, from: "08:00", to: "09:00"
      completed.start
      completed.finish outcome: "return_needed", notes: "Needs a washer."
      create_visit on: Date.current, from: "09:30", to: "10:30"
      create_visit job: jobs(:heater), on: Date.current, from: "12:00", to: "14:00"
      create_visit on: Date.current, from: "15:00", to: "17:00"
      tomorrow_job = customers(:ben).jobs.create!(title: "Check porch light", address: "25 Example Road, Victoria")
      create_visit job: tomorrow_job, on: Date.tomorrow

      sign_in_as "technician"
      assert_current_path "/my-visits"
      assert_selector "h1", exact_text: "Jobs"
      assert_selector "#jobs li:first-child", text: /Up next.*No hot water/m
      assert_selector "#jobs li", count: 4
      assert_selector "#jobs li:last-child", text: "Completed, return visit needed"
      completed_card = find("#jobs li", text: "Completed, return visit needed")
      scheduled_card = find("#jobs li", text: /3:00 p.m. to 5:00 p.m./)
      refute_equal scheduled_card.style("background-color"), completed_card.style("background-color")
      assert_no_text tomorrow_job.title
      assert_no_sideways_scrolling

      find("a[aria-label='Next day']").click
      assert_current_path "/my-visits?date=#{Date.tomorrow.iso8601}"
      find("a[aria-label='Previous day']").click
      assert_selector "main summary", exact_text: "Wednesday, December 16, 2026"

      find("main summary").send_keys :enter
      assert_no_sideways_scrolling
      fill_in "Go to date", with: Date.tomorrow
      find_button("Go").send_keys :enter
      assert_selector "main summary", exact_text: "Thursday, December 17, 2026"
      assert_current_path "/my-visits?date=#{Date.tomorrow.iso8601}"
      assert_selector "#jobs li:first-child", text: /Up next.*Check porch light/m
      assert_selector "#jobs li", count: 1
      assert_no_text "No hot water"

      click_link tomorrow_job.title
      click_link "Back to jobs"
      assert_current_path "/my-visits?date=#{Date.tomorrow.iso8601}"
      click_link "Today"
      assert_current_path "/my-visits"
      assert_selector "#jobs li:first-child", text: /Up next.*No hot water/m
    end
  end

  test "an old tab can't replace newer notes, and lets the technician combine them" do
    started = create_visit on: Date.current
    started.start
    sign_in_as "technician"
    visit "/my-visits/#{started.id}"
    old_tab = current_window
    new_tab = open_new_window

    within_window new_tab do
      visit "/my-visits/#{started.id}"
      fill_in "Notes", with: "Needs cartridge 12B"
      click_button "Save notes"
      assert_text "Notes saved."
    end
    new_tab.close

    switch_to_window old_tab
    fill_in "Notes", with: "Valve is behind the dryer"
    click_button "Save notes"
    assert_selector "[role=alert]", text: "visit was updated after you opened this page"
    assert_selector "#saved-notes", text: "Needs cartridge 12B"
    assert_field "Notes", with: "Valve is behind the dryer"
    assert_no_sideways_scrolling

    fill_in "Notes", with: "Needs cartridge 12B. Valve is behind the dryer"
    click_button "Save notes"
    assert_text "Notes saved."
    assert_no_selector "#saved-notes"
    assert_equal "Needs cartridge 12B. Valve is behind the dryer", started.reload.notes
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
