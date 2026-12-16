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

  test "closing a job records the reason, and takes it out of the queue without completing it" do
    work_on_visit "return_needed"

    assert @job.close(" Customer hired someone else. ")

    @job.reload
    assert @job.closed?
    assert_equal "Customer hired someone else.", @job.closed_reason
    assert_not @job.complete?
    assert_not @job.needs_return_visit?
    assert_not_includes Job.awaiting_booking, @job
    assert_not_includes Job.awaiting_return, @job
  end

  test "a job can't be closed without a reason" do
    [ nil, "", "  \n" ].each do |reason|
      assert_not @job.close(reason)
      assert_equal [ "Reason can't be blank" ], @job.errors.full_messages
    end

    assert_not @job.reload.closed?
  end

  test "a job with a visit scheduled or in progress can't be closed" do
    visit = create_visit(on: Date.current)
    assert_not @job.close("Moved away")
    assert_match(/visit/, @job.errors.full_messages.to_sentence)

    visit.start
    assert_not @job.close("Moved away")
    assert_not @job.reload.closed?
  end

  test "a complete or closed job can't be closed again" do
    jobs(:heater).close("Moved away")
    assert_not jobs(:heater).close("Another reason")
    assert_equal "Moved away", jobs(:heater).reload.closed_reason

    work_on_visit "finished"
    assert_not @job.close("Moved away")
    assert_not @job.reload.closed?
  end

  test "the database refuses a closed job with no reason" do
    assert_raises(ActiveRecord::CheckViolation) { @job.update_columns(closed_at: Time.current) }
  end

  private
    def work_on_visit(outcome)
      visit = create_visit(on: Date.current)
      visit.start
      assert visit.finish(outcome: outcome, notes: "Note")
    end
end
