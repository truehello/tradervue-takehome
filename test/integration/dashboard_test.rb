require "test_helper"

class DashboardTest < ActionDispatch::IntegrationTest
  setup do
    # Midday in Victoria, so some of today's windows are over and some aren't.
    travel_to Time.zone.local(2027, 3, 10, 12, 0)
    post "/session", params: { email_address: "grace@example.com", password: "password" }
  end

  test "counts today's booked visits, and how many are in progress or completed, in Victoria's day" do
    create_visit on: Date.current, from: "14:00", to: "16:00"
    create_visit(on: Date.current, from: "10:00", to: "13:00").start
    done = create_visit(on: Date.current, from: "7:00", to: "9:00")
    done.start
    done.finish outcome: "return_needed", notes: "Part"
    create_visit(on: Date.current, from: "16:00", to: "18:00").cancel
    # 6 p.m. in Victoria is already the next day in UTC.
    create_visit on: Date.current, from: "18:00", to: "19:00"
    create_visit on: Date.tomorrow
    create_visit on: Date.yesterday, from: "18:00", to: "19:00"

    get "/dashboard"

    # Two not started, one in progress, and one completed. The canceled visit is left out.
    assert_select "#scheduled-count", "4"
    assert_select "#in-progress-count", "1"
    assert_select "#completed-count", "1"
    assert_select "section[aria-labelledby='today-heading'] dt .rounded-full svg[aria-hidden=true]", 3
  end

  test "shows yesterday's booked and completed visits beside today's, whichever day is displayed" do
    create_visit on: Date.current, from: "14:00", to: "16:00"
    done = create_visit on: Date.yesterday, from: "7:00", to: "9:00"
    done.start
    done.finish outcome: "finished", notes: ""
    create_visit on: Date.yesterday, from: "10:00", to: "12:00"
    # 6 p.m. in Victoria is already the next day in UTC.
    create_visit on: Date.yesterday, from: "18:00", to: "19:00"
    create_visit(on: Date.yesterday, from: "13:00", to: "15:00").cancel
    create_visit on: Date.yesterday - 1

    [ nil, Date.yesterday, Date.tomorrow ].each do |date|
      get "/dashboard", params: { date: date }.compact

      assert_select "#scheduled-count", "1"
      assert_select "#scheduled-yesterday", "Yesterday 3"
      assert_select "#completed-count", "0"
      assert_select "#completed-yesterday", "Yesterday 1"
      assert_select "#in-progress-yesterday", 0
    end
  end

  test "shows zeros when nothing was booked yesterday" do
    get "/dashboard"

    assert_select "#scheduled-yesterday", "Yesterday 0"
    assert_select "#completed-yesterday", "Yesterday 0"
  end

  test "shows today's read-only team timeline directly below the stats" do
    visit = create_visit on: Date.current, from: "14:00", to: "16:00"
    create_visit(on: Date.current, from: "16:00", to: "18:00").cancel
    create_visit job: jobs(:heater), technician: users(:priya), on: Date.tomorrow

    get "/dashboard"

    assert_select "main > section[aria-labelledby='today-heading'] + section#technician-schedule" do
      assert_select "#day-board li", 1
      assert_select "#day-board section", text: /Priya.*0 visits/m
      assert_select "#day-board a[href=?][aria-label*='2 to 4 p.m.']", "/job-history/#{visit.job_id}", text: /Leaking kitchen tap.*12 Example Street, Victoria.*Ana Demo/m
    end
    assert_select "#queue, main a[href^='/jobs/'], main a[href='/bookings/new']", 0
    assert_not_includes response.body, visit.job.customer.phone
  end

  test "the owner's list and job history show the service address" do
    job = jobs(:tap)
    job.update!(address: "77 Rental Road, Langford, BC")
    create_visit on: Date.current, from: "14:00", to: "16:00"

    get "/dashboard", params: { view: "list" }

    assert_select "#day-list li", text: /Leaking kitchen tap.*Ana Demo.*77 Rental Road, Langford, BC/m
    assert_select "#day-list a[href=?]", "/job-history/#{job.id}"
    assert_not_includes response.body, job.customer.phone

    get "/job-history/#{job.id}"

    assert_select "main", text: /77 Rental Road, Langford, BC/
    assert_not_includes response.body, job.customer.phone
  end

  test "lists open visits past their scheduled end, and nothing else" do
    late = create_visit on: Date.current, from: "9:00", to: "11:00"
    create_visit job: jobs(:heater), on: Date.current, from: "13:00", to: "14:00"
    get "/dashboard"
    assert_select "#overdue li", 1
    assert_select "#overdue a[href=?]", "/job-history/#{late.job_id}"
    assert_select "#overdue li .rounded-full.bg-blue-100 svg[aria-hidden=true]"

    late.start
    late.finish outcome: "finished", notes: ""
    get "/dashboard"
    assert_select "#overdue li", 0
  end

  test "lists jobs waiting for a return visit, but not new jobs that were never visited" do
    visit = create_visit on: Date.current, from: "9:00", to: "11:00"
    visit.start
    visit.finish outcome: "return_needed", notes: "Needs a part"

    get "/dashboard"

    assert_select "#awaiting-return li", 1
    assert_select "#awaiting-return li", /Leaking kitchen tap/
  end

  test "a job's history shows every visit, without phone numbers or ways to change it" do
    create_visit(on: Date.tomorrow).cancel
    create_visit on: Date.tomorrow

    get "/job-history/#{jobs(:tap).id}"

    assert_select "#visits li", 2
    assert_select "#visits li", /Canceled/
    assert_select "#visits li .rounded-full svg[aria-hidden=true]", 2
    assert_select "main form, main button", 0
    assert_not_includes response.body, customers(:ana).phone
  end

  test "a closed job leaves the return queue, and its history shows the owner why" do
    visit = create_visit on: Date.current, from: "9:00", to: "11:00"
    visit.start
    visit.finish outcome: "return_needed", notes: "Needs a part"
    jobs(:tap).close "Customer hired someone else"

    get "/dashboard"
    assert_select "#awaiting-return li", 0

    get "/job-history/#{jobs(:tap).id}"
    assert_select "main", /Closed without finishing.*Customer hired someone else/m
    assert_select "#visits li", 1
  end

  test "the completed jobs table shows only jobs completed on the chosen day" do
    complete_job jobs(:tap), at: "2027-03-09 00:00"
    complete_job jobs(:heater), at: "2027-03-09 23:59"
    day_before = customers(:ana).jobs.create!(title: "Day before", address: "1 Example Street", completed_at: Time.zone.parse("2027-03-08 23:59"))
    day_after = customers(:ana).jobs.create!(title: "Day after", address: "2 Example Street", completed_at: Time.zone.parse("2027-03-10 00:00"))
    customers(:ana).jobs.create!(title: "Open repair", address: "3 Example Street")
    customers(:ana).jobs.create!(title: "Abandoned", address: "4 Example Street", closed_at: Time.zone.parse("2027-03-09 12:00"), closed_reason: "Hired someone else")

    get "/dashboard", params: { date: "2027-03-09" }

    assert_equal [ "No hot water", "Leaking kitchen tap" ], css_select("#completed-jobs li a").map(&:text)
    assert_select "#completed-jobs a[href=?]", "/job-history/#{jobs(:tap).id}"
    assert_select "#completed-jobs li", /No hot water.*Complete.*11:59 p.m./m

    get "/dashboard"

    assert_equal [ day_after.title ], css_select("#completed-jobs li a").map(&:text)
    assert_not_includes css_select("#completed-jobs").text, day_before.title
  end

  test "a day without completed jobs says so" do
    get "/dashboard", params: { date: "2027-03-09" }

    assert_select "#completed-jobs li", 0
    assert_select "#completed-jobs", /No jobs were completed on this day/
  end

  test "both date pickers show the chosen day and keep the list view, and the lower one returns to its table" do
    get "/dashboard", params: { date: "2027-03-09", view: "list" }

    assert_select "#schedule-date", "Tuesday, March 9, 2027"
    assert_select "#history-date", "Tuesday, March 9, 2027"
    assert_select "#technician-schedule a[aria-label='Next day'][href=?]", "/dashboard?date=2027-03-10&view=list"
    assert_select "#job-history a[aria-label='Next day'][href=?]", "/dashboard?date=2027-03-10&view=list#job-history"
    assert_select "#job-history form[action=?] input[type=hidden][name=view][value=list]", "/dashboard#job-history"
    ids = css_select("[id]").map { it["id"] }
    assert_equal ids.uniq, ids
  end

  test "the dashboard has no phone numbers" do
    create_visit on: Date.current, from: "9:00", to: "11:00"
    get "/dashboard"

    assert_not_includes response.body, customers(:ana).phone
  end

  private
    def complete_job(job, at:)
      job.update!(completed_at: Time.zone.parse(at))
    end
end
