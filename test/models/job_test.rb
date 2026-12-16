require "test_helper"

class JobTest < ActiveSupport::TestCase
  setup { @job = jobs(:tap) }

  test "an open job with no visit booked is in the queue" do
    assert_includes Job.awaiting_booking, @job
    create_visit
    assert_not_includes Job.awaiting_booking, @job
  end

  test "a job returns to the queue when a return is needed, and leaves once it's booked" do
    work_on_visit "return_needed"
    assert_not @job.reload.complete?
    assert_includes Job.awaiting_booking, @job
    assert @job.needs_return_visit?

    create_visit
    assert_not_includes Job.awaiting_booking, @job
  end

  test "canceling the return puts the job back in the queue and keeps both visits" do
    work_on_visit "return_needed"
    create_visit.cancel

    assert_includes Job.awaiting_booking, @job
    assert_equal %w[ canceled completed ], @job.visits.pluck(:status).sort
  end

  test "canceling one visit leaves the job out of the queue while another is arranged" do
    first = create_visit
    create_visit from: "14:00", to: "16:00"
    first.cancel

    assert_not_includes Job.awaiting_booking, @job
  end

  test "a finished repair stays open while another visit is arranged, then completes when it's canceled" do
    spare = create_visit
    work_on_visit "finished"
    assert_not @job.reload.complete?

    spare.cancel

    assert @job.reload.complete?
    assert_not_includes Job.awaiting_booking, @job
  end

  private
    def work_on_visit(outcome)
      visit = create_visit(on: Date.current)
      visit.start
      assert visit.finish(outcome: outcome, notes: "Note")
    end
end
