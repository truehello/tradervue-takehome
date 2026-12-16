require "test_helper"

class BookingTest < ActionDispatch::IntegrationTest
  setup do
    sign_in "nora"
    @job = jobs(:tap)
  end

  test "booking a queued job puts it on the schedule and says who to call" do
    get "/schedule", params: { date: Date.tomorrow }
    assert_select "#queue li", /Leaking kitchen tap/

    assert_difference -> { @job.visits.count }, 1 do
      book @job
    end
    assert_redirected_to "/jobs/#{@job.id}"
    follow_redirect!
    assert_select "[role=status]", /Call Ana Demo at 250-555-0101 to confirm/

    get "/schedule", params: { date: Date.tomorrow }
    assert_select "#queue li", text: /Leaking kitchen tap/, count: 0
    assert_select "#day-board section", /Sam.*Leaking kitchen tap/m
    assert_select "#day-board a[aria-label*='10 a.m. to 12 p.m.']"
  end

  test "calendar cards keep the window in their accessible details and show the client and status pill" do
    @job.update!(address: "77 Rental Road, Langford, BC")
    create_visit from: "13:00", to: "15:00"
    create_visit job: jobs(:heater), from: "10:30", to: "12:00"
    create_visit technician: users(:priya), from: "8:00", to: "9:30"

    get "/schedule", params: { date: Date.tomorrow }

    assert_select "#day-board a", text: /1 to 3 p\.m\.|10:30 a\.m\. to 12 p\.m\.|8 to 9:30 a\.m\./, count: 0
    assert_select "#day-board a[aria-label*='1 to 3 p.m.']"
    assert_select "#day-board a[aria-label*='10:30 a.m. to 12 p.m.']"
    assert_select "#day-board a[aria-label*='8 to 9:30 a.m.']"
    assert_select "#day-board a[href=?]", "/jobs/#{@job.id}", text: /Leaking kitchen tap.*77 Rental Road, Langford, BC.*Ana Demo.*Scheduled/m
    assert_select "#day-board a span.text-blue-700", text: "Leaking kitchen tap"
    assert_select "#day-board a .rounded-full svg[aria-hidden=true]", 3
  end

  test "an overlap is refused, keeps the first booking, and leaves the second job in the queue" do
    book @job
    book jobs(:heater), start_time: "11:30", end_time: "12:30"

    assert_response :conflict
    assert_select "[role=alert]", /Sam is already booked during that time/
    assert_select "select[name='booking[start_time]'] option[selected][value='11:30']"
    assert_equal @job, Visit.sole.job
    assert_includes Job.awaiting_booking, jobs(:heater)
  end

  test "an adjacent visit is accepted" do
    book @job
    book jobs(:heater), start_time: "12:00"

    assert_equal 2, Visit.count
  end

  test "invalid choices are refused with a reason" do
    {
      { date: Date.yesterday } => /hasn't passed/,
      { date: Date.current.next_year + 1 } => /Date must be no more than one year ahead/,
      { date: "" } => /Date can't be blank/,
      { date: "not-a-date" } => /Date can't be blank/,
      { start_time: "6:30" } => /Start time must be chosen/,
      { end_time: "19:30" } => /End time must be chosen/,
      { end_time: "" } => /End time must be chosen/,
      { end_time: "10:30" } => /at least one hour/,
      { end_time: "09:00" } => /at least one hour/,
      { technician_id: "" } => /Technician must be chosen/,
      { technician_id: users(:nora).id } => /Technician must be chosen/
    }.each do |changes, message|
      assert_no_difference -> { Visit.count }, changes.to_s do
        book @job, **changes
      end
      assert_response :unprocessable_entity
      assert_select "[role=alert]", message
    end
  end

  test "an old form can't book the same job twice" do
    old_version = @job.lock_version
    book @job
    book @job, technician_id: users(:priya).id, version: old_version

    assert_response :conflict
    assert_select "[role=alert]", /Someone else changed this job/
    assert_equal 1, @job.visits.count
  end

  test "rescheduling moves the visit and frees the old time" do
    visit = create_visit
    reschedule visit, start_time: "14:00", technician_id: users(:priya).id

    assert_redirected_to "/jobs/#{@job.id}"
    visit.reload
    assert_equal [ users(:priya), tomorrow_at("14:00") ], [ visit.technician, visit.starts_at ]
    assert create_visit(job: jobs(:heater)).persisted?
  end

  test "rescheduling into another visit is refused and changes nothing" do
    create_visit job: jobs(:heater), from: "14:00", to: "16:00"
    visit = create_visit

    reschedule visit, start_time: "15:00"

    assert_response :conflict
    assert_equal tomorrow_at("10:00"), visit.reload.starts_at
  end

  test "rescheduling beyond one year is refused and changes nothing" do
    visit = create_visit
    original = visit.attributes

    reschedule visit, date: Date.current.next_year + 1, technician_id: users(:priya).id

    assert_response :unprocessable_entity
    assert_select "[role=alert]", /Date must be no more than one year ahead/
    assert_equal original, visit.reload.attributes
  end

  test "an old reschedule form can't undo a coworker's change" do
    visit = create_visit
    old_version = visit.lock_version
    reschedule visit, start_time: "14:00"
    reschedule visit, start_time: "08:00", version: old_version

    assert_response :conflict
    assert_equal tomorrow_at("14:00"), visit.reload.starts_at
  end

  test "work already under way can't be rescheduled or canceled" do
    visit = create_visit on: Date.current
    visit.start

    reschedule visit, start_time: "14:00"
    assert_response :conflict
    post "/visits/#{visit.id}/cancellation", params: { version: visit.lock_version }
    follow_redirect!
    assert_select "[role=alert]", /can't be canceled because it's in progress/
    assert visit.reload.in_progress?
  end

  test "canceling keeps the visit in the job's history and returns the job to the queue" do
    visit = create_visit

    post "/visits/#{visit.id}/cancellation", params: { version: visit.lock_version }

    assert_redirected_to "/jobs/#{@job.id}"
    follow_redirect!
    assert_select "[role=status]", /Call Ana Demo at 250-555-0101/
    assert_select "#visits li", /Canceled/
    get "/schedule", params: { date: Date.tomorrow }
    assert_select "#queue li", /Leaking kitchen tap/
    assert_select "#day-board li", 0
  end

  test "canceling requires a valid version from the confirmation form" do
    visit = create_visit

    [ {}, { version: "invalid" } ].each do |form|
      post "/visits/#{visit.id}/cancellation", params: form
      follow_redirect!

      assert_select "[role=alert]", /Review the current appointment before canceling/
      assert visit.reload.scheduled?
    end
  end

  test "the queue shows why a return visit is needed" do
    visit = create_visit on: Date.current
    visit.start
    visit.finish(outcome: "return_needed", notes: "Needs a new valve")

    get "/schedule"

    assert_select "#queue li", /Return visit needed.*Needs a new valve/m
  end

  test "an unreadable schedule date falls back to today" do
    [ "nope", "2026-99-99", [ "x" ] ].each do |date|
      get "/schedule", params: { date: date }
      assert_response :ok
      assert_select "#schedule-date", /#{Date.current.strftime("%A, %B %-d")}/
    end
  end

  test "the form suggests the next day that can still be booked" do
    { "2027-03-10 17:59" => "2027-03-10", "2027-03-10 18:01" => "2027-03-11" }.each do |now, expected|
      travel_to Time.zone.parse(now)
      sign_in "nora"
      get "/schedule"
      link = css_select("#queue a[href*='/jobs/#{@job.id}/visits/new']").first["href"]
      get link

      assert_select "input[name='booking[date]'][value='#{expected}'][min='#{expected}']"
    end
  end

  test "a complete job can't be booked" do
    @job.update!(completed_at: Time.current)
    book @job

    assert_response :conflict
    assert_equal 0, Visit.count
  end

  test "the schedule counts the day's visits by status, without canceled ones" do
    create_visit on: Date.current, from: "8:00", to: "9:00"
    create_visit(on: Date.current, from: "10:00", to: "11:00").start
    create_visit(on: Date.current, from: "12:00", to: "13:00").cancel

    get "/schedule"

    assert_select "#day-total", "2 visits"
    assert_select "#day-counts", /Scheduled\s+1\s+In progress\s+1\s+Completed\s+0/
    assert_select "#day-counts dt .rounded-full svg[aria-hidden=true]", 3
  end

  private
    def sign_in(name)
      post "/session", params: { email_address: "#{name}@example.com", password: "password" }
    end

    def choices(record, **changes)
      starts = changes.fetch(:start_time, "10:00")
      { technician_id: users(:sam).id, date: Date.tomorrow, start_time: starts, version: record.reload.lock_version,
        end_time: format("%02d:%s", starts.to_i + 2, starts.last(2)) }.merge(changes)
    end

    def book(job, **changes)
      post "/jobs/#{job.id}/visits", params: { booking: choices(job, **changes) }
    end

    def reschedule(visit, **changes)
      patch "/visits/#{visit.id}", params: { booking: choices(visit, **changes) }
    end
end
