require "test_helper"

class MyVisitsTest < ActionDispatch::IntegrationTest
  setup { post "/session", params: { email_address: "sam@example.com", password: "password" } }

  test "shows just the selected day and defaults to today" do
    today = create_visit on: Date.current
    earlier = create_visit on: Date.yesterday
    tomorrow = create_visit on: Date.tomorrow
    create_visit technician: users(:priya), on: Date.tomorrow
    create_visit(from: "14:00", to: "16:00", on: Date.tomorrow).cancel

    { nil => today, "bad-date" => today, Date.yesterday.iso8601 => earlier, Date.tomorrow.iso8601 => tomorrow }.each do |date, expected|
      get "/my-visits", params: { date: date }

      assert_select "main h1", "Jobs"
      assert_equal [ "/my-visits/#{expected.id}" ], css_select("main a[href^='/my-visits/']").map { it["href"] }
    end
  end

  test "completed visits go last, after the next visit and the rest of the day in time order" do
    travel_to Time.zone.local(2026, 12, 16, 11) do
      early_done, late_done = [ %w[ 7:00 8:00 ], %w[ 8:00 9:00 ] ].map do |from, to|
        create_visit(on: Date.current, from: from, to: to).tap do |visit|
          visit.start
          visit.finish outcome: "return_needed", notes: "Needs a washer."
        end
      end
      in_progress = create_visit on: Date.current, from: "9:30", to: "10:30"
      in_progress.start
      up_next = create_visit on: Date.current, from: "12:00", to: "14:00"
      later = create_visit on: Date.current, from: "15:00", to: "17:00"
      post "/session", params: { email_address: "sam@example.com", password: "password" }

      get "/my-visits"

      assert_equal [ up_next, in_progress, later, early_done, late_done ].map { "/my-visits/#{it.id}" },
        css_select("#jobs li a").map { it["href"] }
    end
  end

  test "today's visits and visit details use the icon status pills" do
    completed = create_visit on: Date.current, from: "8:00", to: "9:00"
    completed.start
    completed.finish outcome: "return_needed", notes: "Needs a new washer."
    in_progress = create_visit on: Date.current, from: "10:00", to: "12:00"
    in_progress.start
    create_visit on: Date.current, from: "14:00", to: "16:00"

    get "/my-visits"

    assert_select "#jobs li span.rounded-full svg[aria-hidden=true]", 3
    assert_select "#jobs li span.rounded-full.bg-emerald-100", text: "Completed, return visit needed"
    assert_select "#jobs li span.rounded-full.bg-amber-100", text: /In progress/
    assert_select "#jobs li span.rounded-full.bg-blue-100", text: /Scheduled/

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
    send_form visit, notes: "Looking at the valve"
    assert_equal "Looking at the valve", visit.reload.notes

    send_form visit, "/finish", outcome: "return_needed", notes: "Part needed"

    assert_redirected_to "/my-visits"
    follow_redirect!
    assert_select "[role=status]", /office will book a return visit/
    assert visit.reload.completed?
    assert_includes Job.awaiting_booking, jobs(:tap)
  end

  test "a refused finish explains why and keeps what was typed" do
    visit = create_visit on: Date.current
    visit.start

    send_form visit, "/finish", notes: "Long note from the field"

    assert_response :unprocessable_entity
    assert_select "[role=alert]", /Outcome must be chosen/
    assert_select "textarea", /Long note from the field/
    assert visit.reload.in_progress?
  end

  test "forms can't change the technician, the time or the status" do
    visit = create_visit on: Date.current
    visit.start

    send_form visit, notes: "ok", status: "completed", technician_id: users(:priya).id,
      starts_at: 1.year.from_now, outcome: "finished"

    visit.reload
    assert_equal [ "ok", "in_progress", users(:sam), nil ], [ visit.notes, visit.status, visit.technician, visit.outcome ]
  end

  test "notes can be corrected after finishing, but not before starting" do
    visit = create_visit on: Date.current
    send_form visit, notes: "Too early"
    assert_response :unprocessable_entity
    assert_equal "", visit.reload.notes

    visit.start
    visit.finish outcome: "return_needed", notes: "Part needed"
    send_form visit, notes: "Part 12B needed"
    assert_equal "Part 12B needed", visit.reload.notes

    send_form visit, notes: ""
    assert_response :unprocessable_entity
    assert_equal "Part 12B needed", visit.reload.notes
  end

  test "notes can be cleared on purpose while the visit is in progress" do
    visit = visit_with_notes "Wrong address"

    send_form visit, notes: ""

    assert_redirected_to "/my-visits/#{visit.id}"
    assert_equal "", visit.reload.notes
  end

  test "a request without a notes field is refused and keeps the saved notes" do
    visit = visit_with_notes "Shut-off valve is behind the dryer"

    { "" => {}, "/finish" => { outcome: "finished" } }.each do |step, fields|
      send_form visit, step, **fields

      assert_response :bad_request
      assert_equal [ "Shut-off valve is behind the dryer", "in_progress" ], visit.reload.values_at(:notes, :status)
    end

    patch "/my-visits/#{visit.id}"
    assert_response :bad_request
    assert_equal "Shut-off valve is behind the dryer", visit.reload.notes
  end

  test "an old page can't replace newer notes, and shows both versions" do
    visit = visit_with_notes "First look"
    old_version = visit.lock_version
    visit.save_notes "Needs cartridge 12B"

    [ "", "/finish" ].product([ old_version, nil ]).each do |step, version|
      send_form visit, step, notes: "Typed in the old tab", outcome: "finished", version: version

      assert_response :conflict
      assert_select "[role=alert]", /visit was updated after you opened this page/
      assert_select "#saved-notes", /Needs cartridge 12B/
      assert_select "textarea", /Typed in the old tab/
      assert_equal [ "Needs cartridge 12B", "in_progress" ], visit.reload.values_at(:notes, :status)
    end

    # The refused page now carries the current version, so saving again is a deliberate choice.
    version = css_select("input[name='visit[version]']").sole["value"]
    send_form visit, notes: "Needs cartridge 12B. Typed in the old tab", version: version
    assert_redirected_to "/my-visits/#{visit.id}"
    assert_equal "Needs cartridge 12B. Typed in the old tab", visit.reload.notes
  end

  test "an old page is warned about newer notes when the visit was finished in another tab" do
    visit = visit_with_notes "First look"
    old_version = visit.lock_version
    visit.finish outcome: "return_needed", notes: "Needs cartridge 12B"

    send_form visit, "/finish", notes: "Typed in the old tab", outcome: "finished", version: old_version

    assert_response :conflict
    assert_select "#saved-notes", /Needs cartridge 12B/
    assert_select "button", text: "Finish visit", count: 0
    assert_equal [ "Needs cartridge 12B", "return_needed" ], visit.reload.values_at(:notes, :outcome)
  end

  private
    # Sends the visit page's form as if the page had just been opened, unless given an older version.
    def send_form(visit, step = "", version: visit.reload.lock_version, **fields)
      patch "/my-visits/#{visit.id}#{step}", params: { visit: { version: version, **fields } }
    end

    def visit_with_notes(notes)
      create_visit(on: Date.current).tap do |visit|
        visit.start
        visit.save_notes notes
      end
    end
end
