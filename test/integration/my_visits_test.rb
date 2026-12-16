require "test_helper"

class MyVisitsTest < ActionDispatch::IntegrationTest
  setup { post "/session", params: { email_address: "sam@example.com", password: "password" } }

  test "lists today's visits in time order, with earlier unfinished work first" do
    create_visit on: Date.current, from: "14:00", to: "16:00"
    create_visit job: jobs(:heater), on: Date.current, from: "8:00", to: "10:00"
    create_visit on: Date.current - 1
    create_visit on: Date.tomorrow
    create_visit technician: users(:priya), on: Date.current

    get "/my-visits"

    assert_select "#today li", 2
    assert_select "#today li:first-child", /8:00 a\.m\..*No hot water/m
    assert_select "#unfinished li", 1
    assert_select "#upcoming li", 1
  end

  test "today's visits and visit details use the icon status pills" do
    completed = create_visit on: Date.current, from: "8:00", to: "9:00"
    completed.start
    completed.finish outcome: "return_needed", notes: "Needs a new washer."
    in_progress = create_visit on: Date.current, from: "10:00", to: "12:00"
    in_progress.start
    create_visit on: Date.current, from: "14:00", to: "16:00"

    get "/my-visits"

    assert_select "#today li span.rounded-full svg[aria-hidden=true]", 3
    assert_select "#today li span.rounded-full.bg-emerald-100", text: "Completed, return visit needed"
    assert_select "#today li span.rounded-full.bg-amber-100", text: /In progress/
    assert_select "#today li span.rounded-full.bg-blue-100", text: /Scheduled/

    get "/my-visits/#{in_progress.id}"

    assert_select "main .rounded-full.bg-amber-100 svg[aria-hidden=true]"
  end

  test "a visit shows the address, the problem and earlier notes, but not the phone number" do
    earlier = create_visit technician: users(:priya), on: Date.current - 2
    earlier.start
    earlier.finish outcome: "return_needed", notes: "Needs a ceramic cartridge"
    visit = create_visit on: Date.current

    get "/my-visits/#{visit.id}"

    assert_response :ok
    assert_select "main", /12 Example Street.*Drips all night.*Needs a ceramic cartridge/m
    assert_not_includes response.body, customers(:ana).phone
  end

  test "a coworker's visit can't be opened or changed" do
    visit = create_visit technician: users(:priya), on: Date.current

    [ [ :get, "" ], [ :patch, "" ], [ :patch, "/start" ], [ :patch, "/finish" ] ].each do |verb, step|
      public_send verb, "/my-visits/#{visit.id}#{step}", params: { visit: { notes: "Sneaky", outcome: "finished" } }
      assert_response :not_found
      assert_not_includes response.body, "12 Example Street"
    end
    assert visit.reload.scheduled?
    assert_equal "", visit.notes
  end

  test "a visit moved to a coworker or canceled is no longer available" do
    moved = create_visit
    canceled = create_visit from: "14:00", to: "16:00"
    get "/my-visits/#{moved.id}"
    assert_response :ok

    moved.update!(technician: users(:priya))
    canceled.cancel

    [ moved, canceled ].each do |visit|
      get "/my-visits/#{visit.id}"
      assert_response :not_found
    end
  end

  test "start, save notes, then finish with a return visit needed" do
    visit = create_visit on: Date.current

    patch "/my-visits/#{visit.id}/start"
    assert_redirected_to "/my-visits/#{visit.id}"
    patch "/my-visits/#{visit.id}", params: { visit: { notes: "Looking at the valve" } }
    assert_equal "Looking at the valve", visit.reload.notes

    patch "/my-visits/#{visit.id}/finish", params: { visit: { outcome: "return_needed", notes: "Part needed" } }

    assert_redirected_to "/my-visits"
    follow_redirect!
    assert_select "[role=status]", /office will book a return visit/
    assert visit.reload.completed?
    assert_includes Job.awaiting_booking, jobs(:tap)
  end

  test "a refused finish explains why and keeps what was typed" do
    visit = create_visit on: Date.current
    visit.start

    patch "/my-visits/#{visit.id}/finish", params: { visit: { notes: "Long note from the field" } }

    assert_response :unprocessable_entity
    assert_select "[role=alert]", /Outcome must be chosen/
    assert_select "textarea", /Long note from the field/
    assert visit.reload.in_progress?
  end

  test "forms can't change the technician, the time or the status" do
    visit = create_visit on: Date.current
    visit.start

    patch "/my-visits/#{visit.id}", params: { visit: { notes: "ok", status: "completed", technician_id: users(:priya).id,
      starts_at: 1.year.from_now, outcome: "finished" } }

    visit.reload
    assert_equal [ "ok", "in_progress", users(:sam), nil ], [ visit.notes, visit.status, visit.technician, visit.outcome ]
  end

  test "notes can be corrected after finishing, but not before starting" do
    visit = create_visit on: Date.current
    patch "/my-visits/#{visit.id}", params: { visit: { notes: "Too early" } }
    assert_response :unprocessable_entity
    assert_equal "", visit.reload.notes

    visit.start
    visit.finish outcome: "return_needed", notes: "Part needed"
    patch "/my-visits/#{visit.id}", params: { visit: { notes: "Part 12B needed" } }
    assert_equal "Part 12B needed", visit.reload.notes

    patch "/my-visits/#{visit.id}", params: { visit: { notes: "" } }
    assert_response :unprocessable_entity
    assert_equal "Part 12B needed", visit.reload.notes
  end
end
