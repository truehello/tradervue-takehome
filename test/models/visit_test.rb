require "test_helper"

class VisitTest < ActiveSupport::TestCase
  test "back-to-back visits are allowed, and so are two technicians at once" do
    create_visit from: "10:00", to: "12:00"

    assert create_visit(job: jobs(:heater), from: "12:00", to: "13:00").persisted?
    assert create_visit(job: jobs(:heater), technician: users(:priya), from: "10:00", to: "12:00").persisted?
  end

  test "the database refuses any overlap for one technician" do
    create_visit from: "10:00", to: "12:00"

    [ %w[ 11:30 12:30 ], %w[ 9:00 10:30 ], %w[ 10:30 11:30 ], %w[ 9:00 13:00 ], %w[ 10:00 12:00 ] ].each do |from, to|
      assert_raises(ActiveRecord::StatementInvalid, "#{from}-#{to}") do
        Visit.transaction(requires_new: true) { create_visit job: jobs(:heater), from: from, to: to }
      end
    end
    assert_equal 1, Visit.count
  end

  test "a canceled visit frees its time" do
    visit = create_visit
    assert visit.cancel

    assert create_visit(job: jobs(:heater)).persisted?
  end

  test "visits stay inside 7 a.m. to 7 p.m., on the half hour, and last at least an hour" do
    { %w[ 7:00 8:00 ] => true, %w[ 18:00 19:00 ] => true, %w[ 7:00 19:00 ] => true,
      %w[ 6:30 8:00 ] => false, %w[ 18:30 19:30 ] => false, %w[ 10:15 11:15 ] => false,
      %w[ 10:00 11:15 ] => false, %w[ 10:00 10:30 ] => false, %w[ 12:00 10:00 ] => false }.each do |(from, to), expected|
      visit = Visit.new(job: jobs(:tap), technician: users(:sam), starts_at: tomorrow_at(from), ends_at: tomorrow_at(to))
      assert_equal expected, visit.valid?, "#{from}-#{to}: #{visit.errors.full_messages}"
    end

    overnight = Visit.new(job: jobs(:tap), technician: users(:sam), starts_at: tomorrow_at("10:00"), ends_at: tomorrow_at("11:00") + 1.day)
    assert_not overnight.valid?
  end

  test "booking hours follow Victoria's clock in summer and winter" do
    [ "2027-01-15", "2027-07-15" ].each do |date|
      visit = create_visit(on: date, from: "7:00", to: "8:00")
      assert_equal 7, visit.reload.starts_at.hour
    end
  end

  test "only technicians can be assigned" do
    visit = Visit.new(job: jobs(:tap), technician: users(:nora), starts_at: tomorrow_at("10:00"), ends_at: tomorrow_at("12:00"))

    assert_not visit.valid?
    assert_includes visit.errors.full_messages, "Technician must be a technician"
  end

  test "a visit goes from scheduled to in progress to completed" do
    visit = create_visit on: Date.current
    assert visit.start
    assert visit.in_progress?
    assert visit.started_at

    assert visit.finish(outcome: "finished", notes: "Replaced the washer.")
    assert visit.completed?
    assert jobs(:tap).reload.complete?
  end

  test "steps can't be skipped, repeated or undone" do
    visit = create_visit on: Date.current
    assert_not visit.finish(outcome: "finished", notes: "")

    visit.start
    assert_not visit.start
    assert_not visit.cancel

    visit.finish(outcome: "finished", notes: "")
    assert_not visit.start
    assert_not visit.cancel
    assert_not visit.finish(outcome: "return_needed", notes: "Again")
    assert_equal "finished", visit.reload.outcome
  end

  test "a canceled visit can't be started" do
    visit = create_visit on: Date.current
    from_old_screen = Visit.find(visit.id)
    visit.cancel

    assert_not from_old_screen.start
    assert visit.reload.canceled?
  end

  test "a reassigned visit can't be started under its previous assignment" do
    visit = create_visit on: Date.current
    from_previous_assignment = Visit.find(visit.id)
    visit.update!(technician: users(:priya))

    assert_raises(ActiveRecord::RecordNotFound) { from_previous_assignment.start }
    assert visit.reload.scheduled?
    assert_equal users(:priya), visit.technician
    assert_nil visit.started_at
  end

  test "a visit can't start before its day" do
    visit = create_visit on: Date.tomorrow

    assert_not visit.start
    assert visit.reload.scheduled?
  end

  test "finishing needs an outcome, and a return visit needs a note" do
    visit = create_visit on: Date.current
    visit.start

    assert_not visit.finish(outcome: nil, notes: "Done")
    assert_not visit.finish(outcome: "elsewhere", notes: "Done")
    assert_not visit.finish(outcome: "return_needed", notes: "  ")
    assert_includes visit.errors.full_messages, "Notes must say what the return visit needs"
    assert visit.reload.in_progress?

    assert visit.finish(outcome: "return_needed", notes: "Needs a valve")
  end

  test "a visit can be finished after its scheduled end" do
    visit = create_visit on: Date.current - 2
    assert visit.start
    assert visit.finish(outcome: "finished", notes: "")
  end
end
