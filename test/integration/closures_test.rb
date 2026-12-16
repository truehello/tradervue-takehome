require "test_helper"

class ClosuresTest < ActionDispatch::IntegrationTest
  setup { post "/session", params: { email_address: "nora@example.com", password: "password" } }

  test "the office closes a job with a reason, and it leaves the queue" do
    get "/jobs/#{jobs(:tap).id}"
    assert_select "a[href=?]", "/jobs/#{jobs(:tap).id}/closure/new"

    close_job "Customer hired someone else"
    assert_redirected_to "/jobs/#{jobs(:tap).id}"

    follow_redirect!
    assert_select "main", /Closed without finishing.*Customer hired someone else/m
    assert_select "a[href$=?]", "/visits/new", 0
    assert_select "a[href$=?]", "/closure/new", 0

    get "/schedule"
    assert_select "#queue", text: /Leaking kitchen tap/, count: 0
  end

  test "a missing or overlong reason is explained, and what was typed is kept" do
    post "/jobs/#{jobs(:tap).id}/closure"
    assert_response :unprocessable_entity
    assert_select "[role=alert] li", "Reason can't be blank"

    close_job "x" * 501
    assert_response :unprocessable_entity
    assert_select "[role=alert] li", /Reason is too long/
    assert_select "textarea", "x" * 501
    assert_not jobs(:tap).reload.closed?
  end

  test "a job with a visit booked can't be closed, and the visit stays" do
    visit = create_visit

    get "/jobs/#{jobs(:tap).id}"
    assert_select "a[href$=?]", "/closure/new", 0

    # The form was already open when a coworker booked the visit.
    close_job "Customer moved away"
    assert_response :unprocessable_entity
    assert_select "[role=alert] li", /Cancel or finish its booked visits/
    assert_select "textarea", "Customer moved away"
    assert visit.reload.scheduled?
    assert_not jobs(:tap).reload.closed?
  end

  test "an old booking form can't book a closed job" do
    version = jobs(:tap).lock_version
    close_job "Customer moved away"

    assert_no_difference -> { Visit.count } do
      post "/jobs/#{jobs(:tap).id}/visits", params: { booking: { technician_id: users(:sam).id, date: Date.tomorrow,
        start_time: "10:00", end_time: "12:00", version: version } }
    end
    assert_response :conflict
    assert_select "[role=alert] li", "This job is closed."
  end

  test "a job can't be closed through the edit form" do
    patch "/jobs/#{jobs(:tap).id}", params: { job: { title: "Tap", closed_at: Time.current, closed_reason: "Sneaky" } }

    assert_equal "Tap", jobs(:tap).reload.title
    assert_not jobs(:tap).closed?
  end

  private
    def close_job(reason)
      post "/jobs/#{jobs(:tap).id}/closure", params: { closure: { reason: reason } }
    end
end
