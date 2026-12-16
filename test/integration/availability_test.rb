require "test_helper"

class AvailabilityTest < ActionDispatch::IntegrationTest
  setup do
    @day = Date.tomorrow
    sign_in "nora"
  end

  test "free windows leave out other visits and time outside the shift" do
    work "09:00", "17:00"
    create_visit from: "10:00", to: "12:00"
    create_visit from: "12:00", to: "13:00"
    create_visit(from: "14:00", to: "15:00").cancel
    create_visit technician: users(:priya), from: "15:00", to: "16:00"
    create_visit on: @day + 1, from: "9:00", to: "10:00"

    assert_equal [ %w[ 09:00 10:00 ], %w[ 13:00 17:00 ] ], free_windows
  end

  test "a visit booked outside a shift that changed later doesn't add time" do
    work "09:00", "12:00"
    create_visit from: "8:00", to: "10:00"
    create_visit from: "14:00", to: "16:00"

    assert_equal [ %w[ 10:00 12:00 ] ], free_windows
  end

  test "a day off has no free windows" do
    users(:sam).update!(weekly_hours: {})

    assert_empty free_windows
  end

  test "the visit being moved doesn't block its own time" do
    moving = create_visit from: "10:00", to: "12:00"
    create_visit from: "14:00", to: "16:00"

    assert_equal [ %w[ 07:00 14:00 ], %w[ 16:00 19:00 ] ], free_windows(moving: moving.id)
  end

  test "only technicians have availability" do
    get "/technicians/#{users(:grace).id}/availability", as: :json

    assert_response :not_found
  end

  test "an expired session doesn't send someone to the raw times after signing in" do
    delete "/session"
    get "/technicians/#{users(:sam).id}/availability", headers: { "Accept" => "application/json" }
    assert_redirected_to "/session/new"

    sign_in "nora"
    assert_redirected_to "/"
  end

  private
    def sign_in(name)
      post "/session", params: { email_address: "#{name}@example.com", password: "password" }
    end

    def work(starts, ends)
      users(:sam).update!(weekly_hours: { WeeklySchedule.day_for(@day) => { start: starts, end: ends } })
    end

    def free_windows(**params)
      get "/technicians/#{users(:sam).id}/availability", params: { date: @day.iso8601, **params }
      assert_response :ok
      response.parsed_body
    end
end
