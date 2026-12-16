require "application_system_test_case"

class RolesTest < ApplicationSystemTestCase
  test "test logins switch between the three roles" do
    visit "/session/new"

    { "technician" => [ "Jobs" ], "office" => [ "Schedule", "Customers" ], "owner" => [ "Dashboard", "Settings" ] }.each do |role, page_names|
      click_button role.humanize
      assert_signed_in_as DemoLogin.find_user(role)
      assert_selector "h1", text: page_names.first
      within("nav") { assert_equal page_names, all("a").map(&:text) }

      sign_out
      assert_current_path "/session/new"
    end
  end

  test "the account menu opens with the keyboard and closes with Escape" do
    sign_in_as "office"
    assert_no_button "Sign out"

    find("header summary").send_keys :enter
    assert_text "Signed in as nora@example.com"
    assert_button "Sign out"

    page.active_element.send_keys :escape
    assert_no_button "Sign out"
    assert_equal "summary", page.active_element.tag_name
  end

  test "a technician opening the dashboard's address is refused" do
    visit "/dashboard"
    assert_current_path "/session/new"
    click_button "Technician"

    assert_current_path "/dashboard"
    assert_selector "h1", exact_text: "You don't have access to this page"
    click_link "Go to your main screen"
    assert_selector "h1", exact_text: "Jobs"
  end

  test "the owner browses the daily schedule and opens a finished job's history" do
    create_visit on: Date.current, from: "14:00", to: "16:00"
    create_visit job: jobs(:heater), technician: users(:priya), on: Date.tomorrow
    create_visit on: Date.tomorrow
    archived_job = customers(:ana).jobs.create!(title: "Outdoor light repaired", address: "25 Fictional Street, Victoria")
    past_visit = create_visit job: archived_job, on: Date.yesterday
    past_visit.start
    past_visit.finish outcome: "finished", notes: "Replaced the fixture."

    sign_in_as "owner"
    assert_selector "#technician-schedule #day-board", text: "Leaking kitchen tap"
    find_link("List").send_keys :enter
    assert_selector "#technician-schedule #day-list", text: "Ana Demo"
    heading_color = find("main h1").style("color")["color"]
    within("#day-list") do
      assert_equal heading_color, find_link("Leaking kitchen tap").style("color")["color"]
      assert_text jobs(:tap).address
    end

    find("#technician-schedule a[aria-label='Next day']").send_keys :enter
    assert_selector "#day-list li", text: /No hot water.*Priya/m
    assert_selector "#day-list li", text: jobs(:heater).address
    assert_selector "#day-total", exact_text: "2 visits"
    assert_selector "#scheduled-count", exact_text: "1"
    assert_no_link "Book job"
    page.current_window.resize_to(390, 844)
    assert_operator page.evaluate_script("document.documentElement.scrollWidth"), :<=, page.evaluate_script("window.innerWidth")

    visit "/dashboard"
    within("#completed-jobs") { click_link archived_job.title }
    assert_selector "h1", exact_text: archived_job.title
    assert_selector "#visits li", text: "Replaced the fixture."
    assert_no_selector "main form"
    assert_text archived_job.address
  ensure
    page.current_window.resize_to(1200, 800)
  end

  test "either date picker changes the schedule and the completed jobs together" do
    create_visit on: Date.tomorrow
    customers(:ana).jobs.create!(title: "Outdoor light repaired", address: "25 Fictional Street, Victoria", completed_at: 1.day.ago)

    sign_in_as "owner"
    assert_text "No jobs were completed on this day."

    within("#job-history") { find("a[aria-label='Previous day']").send_keys :enter }
    assert_selector "#completed-jobs li", text: "Outdoor light repaired"
    assert_dates Date.yesterday
    assert_job_history_in_view

    within("#technician-schedule") { pick_date Date.tomorrow }
    assert_dates Date.tomorrow
    assert_selector "#day-board", text: "Leaking kitchen tap"
    assert_no_selector "#completed-jobs li"

    within("#job-history") { pick_date Date.yesterday }
    assert_selector "#completed-jobs li", text: "Outdoor light repaired"
    assert_dates Date.yesterday
    assert_job_history_in_view
  end

  test "the owner finds a job with no visits on the day it was closed" do
    # At 6:30 p.m. in Victoria, it is already the next day in UTC.
    travel_to Date.current.in_time_zone.change(hour: 18, min: 30)
    title = "Blocked drain"
    reason = "Customer hired someone else."
    earlier_job = customers(:ana).jobs.create!(title: "Loose gate latch", address: "25 Fictional Street, Victoria",
      closed_at: 1.hour.ago, closed_reason: "Customer canceled the work.")

    sign_in_as "office"
    click_link "Book job"
    select "Ana Demo", from: "Customer"
    fill_in "Service", with: title, exact: true
    check "Schedule later"
    click_button "Save job"
    click_link "Close job"
    fill_in "Reason", with: reason
    click_button "Close job"
    assert_text "Job closed."
    sign_out

    sign_in_as "owner"
    within("#closed-jobs") do
      assert_equal [ title, earlier_job.title ], all(:link).map(&:text)
      assert_selector "li", text: /Blocked drain.*Ana Demo.*6:30 p\.m\./m
      click_link title
    end
    assert_selector "h1", exact_text: title
    assert_text reason
    assert_text "No visits yet."

    click_link "Back to dashboard"
    within("#job-history") { pick_date Date.tomorrow }
    within("#closed-jobs") do
      assert_text "No jobs were closed on this day."
      assert_no_link title
    end
  end

  test "adding a role to the form before submitting it doesn't change the role" do
    visit "/session/new"
    page.execute_script(<<~JS)
      const form = document.querySelector("form[action='/session']")
      for (const name of ["role", "user[role]"]) {
        const input = document.createElement("input")
        Object.assign(input, { type: "hidden", name, value: "owner" })
        form.append(input)
      }
    JS
    sign_in users(:sam)

    assert_signed_in_as users(:sam)
    visit "/dashboard"
    assert_selector "h1", exact_text: "You don't have access to this page"
    assert_equal "technician", users(:sam).reload.role
  end

  private
    def pick_date(date)
      find("details summary").send_keys :enter
      fill_in "Go to date", with: date
      click_button "Go"
    end

    def assert_dates(date)
      label = date.strftime("%A, %B %-d, %Y")
      assert_selector "#schedule-date", exact_text: label
      assert_selector "#history-date", exact_text: label
    end

    def assert_job_history_in_view
      assert_equal "#job-history", URI(page.current_url).fragment.then { "##{it}" }
      top = page.evaluate_script("document.querySelector('#job-history').getBoundingClientRect().top")
      assert_operator top, :>=, 0
      assert_operator top, :<, page.evaluate_script("window.innerHeight")
    end
end
