require "test_helper"

# The Book job page, which adds a job and books its first visit in one step.
class JobBookingTest < ActionDispatch::IntegrationTest
  setup { post "/session", params: { email_address: "nora@example.com", password: "password" } }

  test "books a new job and its visit together" do
    book_job

    job = Job.find_by!(title: "Blocked drain")
    assert_redirected_to "/jobs/#{job.id}"
    assert_equal customers(:ana), job.customer
    visit = job.visits.sole
    assert_equal [ users(:sam), tomorrow_at("10:00"), tomorrow_at("12:00") ], [ visit.technician, visit.starts_at, visit.ends_at ]
    follow_redirect!
    assert_select "[role=status]", /Job booked\. Call Ana Demo at 250-555-0101 to confirm the time/
  end

  test "a double booking saves neither the job nor the visit, and keeps what was typed" do
    taken = create_visit job: jobs(:heater), from: "11:00", to: "13:00"

    assert_no_difference -> { Job.count } do
      book_job
    end

    assert_response :conflict
    assert_equal taken, Visit.sole
    assert_select "[role=alert] li", /Sam is already booked during that time/
    assert_select "select[name='job[customer_id]'] option[selected]", "Ana Demo"
    assert_select "input[name='job[title]'][value=?]", "Blocked drain"
    assert_select "select[name='booking[start_time]'] option[selected][value='10:00']"

    # Sending the corrected form again works.
    book_job booking: { start_time: "13:00", end_time: "14:00" }
    assert_equal 1, Job.find_by!(title: "Blocked drain").visits.count
  end

  test "problems with the job and the visit are all listed at once, and nothing is saved" do
    assert_no_difference -> { Job.count + Visit.count } do
      book_job job: { title: "", customer_id: "0" }, booking: { technician_id: "", end_time: "" }
    end

    assert_response :unprocessable_entity
    [ "Customer must be chosen", "Service can't be blank", "Technician must be chosen", "End time must be chosen from the list" ].each do |message|
      assert_select "[role=alert] li", message
    end
  end

  test "a visit time that isn't allowed saves no job" do
    { { date: Date.yesterday } => /hasn't passed/, { end_time: "10:30" } => /at least one hour/ }.each do |booking, message|
      assert_no_difference -> { Job.count + Visit.count } do
        book_job booking: booking
      end
      assert_response :unprocessable_entity
      assert_select "[role=alert] li", message
    end
  end

  test "new jobs can be booked through the calendar anniversary" do
    travel_to Time.zone.local(2028, 2, 29, 8) do
      post "/session", params: { email_address: "nora@example.com", password: "password" }

      assert_no_difference [ -> { Job.count }, -> { Visit.count } ] do
        book_job booking: { date: "2029-03-01" }
      end
      assert_response :unprocessable_entity
      assert_select "[role=alert] li", "Date must be no more than one year ahead"

      book_job booking: { date: "2029-02-28" }

      job = Job.find_by!(title: "Blocked drain")
      assert_redirected_to "/jobs/#{job.id}"
      assert_equal Time.zone.local(2029, 2, 28, 10), job.visits.sole.starts_at
    end
  end

  test "schedule later saves the job without a visit, ignoring the visit fields" do
    assert_no_difference -> { Visit.count } do
      book_job schedule_later: "1", booking: { date: Date.current.next_year + 1 }
    end

    job = Job.find_by!(title: "Blocked drain")
    assert_redirected_to "/jobs/#{job.id}"
    assert_includes Job.awaiting_booking, job
    follow_redirect!
    assert_select "[role=status]", /Job saved/
  end

  test "a refused schedule-later form comes back with the box still ticked" do
    book_job schedule_later: "1", job: { address: "" }

    assert_response :unprocessable_entity
    assert_select "input[type=checkbox][name=schedule_later][checked]"
    assert_select "fieldset[disabled] select[name='booking[technician_id]']"
  end

  test "the form can't set a job's progress" do
    book_job schedule_later: "1", job: { completed_at: Time.current, closed_at: Time.current, closed_reason: "Sneaky" }

    assert Job.find_by!(title: "Blocked drain").open?
  end

  test "the schedule and customer pages open the form with the day or customer filled in" do
    get "/schedule", params: { date: Date.tomorrow }
    get css_select("main a").find { it.text.strip == "Book job" }["href"]
    assert_select "input[name='booking[date]'][value=?]", Date.tomorrow.iso8601

    get "/customers/#{customers(:ben).id}"
    get css_select("main a").find { it.text.strip == "Book job" }["href"]
    assert_select "select[name='job[customer_id]'] option[selected]", "Ben Sample"
    assert_select "input[name='job[address]'][value=?]", "34 Sample Avenue, Saanich, BC"
  end

  private
    def book_job(job: {}, booking: {}, **options)
      post "/bookings", params: {
        job: { customer_id: customers(:ana).id, title: "Blocked drain", address: "5 Test Road", description: "Slow" }.merge(job),
        booking: { technician_id: users(:sam).id, date: Date.tomorrow, start_time: "10:00", end_time: "12:00" }.merge(booking),
        **options
      }
    end
end
