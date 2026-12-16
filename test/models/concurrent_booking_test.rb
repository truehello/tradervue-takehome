require "test_helper"

# Uses real commits on separate database connections, as two office browsers would.
class ConcurrentBookingTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  teardown do
    Visit.delete_all
    Job.update_all(closed_at: nil, closed_reason: nil)
  end

  test "when two office staff book overlapping times at once, exactly one booking is saved" do
    10.times do
      Visit.delete_all
      bookings = [
        booking(jobs(:tap), start_time: "10:00"),
        booking(jobs(:heater), start_time: "11:30")
      ]

      results = at_the_same_time(bookings)

      assert_equal [ false, true ], results.sort_by(&:to_s)
      winner, loser = results.first ? bookings : bookings.reverse
      saved = Visit.sole
      assert_equal winner.visit.job, saved.job
      assert_equal winner.visit.starts_at, saved.starts_at
      assert_match(/already booked/, loser.errors.full_messages.to_sentence)
    end
  end

  test "when two office staff book the same job at once, exactly one booking is saved" do
    bookings = [ users(:sam), users(:priya) ].map { booking(Job.find(jobs(:tap).id), technician: it) }

    results = at_the_same_time(bookings)

    assert_equal [ false, true ], results.sort_by(&:to_s)
    assert_equal 1, Visit.count
    assert_match(/changed this job/, bookings[results.index(false)].errors.full_messages.to_sentence)
  end

  test "when one person books a job as another closes it, only one change is saved" do
    # Closing does less work first, so it gets a later start each time. That way each side wins some of the races.
    20.times do |milliseconds|
      Visit.delete_all
      Job.update_all(closed_at: nil, closed_reason: nil)
      closing = Job.find(jobs(:tap).id)

      results = at_the_same_time([ booking(Job.find(closing.id)), closing ]) do |change|
        next change.save unless change.is_a?(Job)

        sleep milliseconds / 1000.0
        change.close("Customer moved away")
      end

      assert_equal [ false, true ], results.sort_by(&:to_s)
      assert_equal results, [ Visit.exists?, closing.reload.closed? ]
    end
  end

  private
    def booking(job, technician: users(:sam), start_time: "10:00")
      Booking.new(visit: job.visits.new, version: job.lock_version, technician_id: technician.id,
        date: Date.tomorrow.iso8601, start_time: start_time, end_time: (Time.zone.parse(start_time) + 2.hours).strftime("%H:%M"))
    end

    def at_the_same_time(bookings, &change)
      change ||= :save.to_proc
      gate = Concurrent::CyclicBarrier.new(bookings.size)
      connections = Concurrent::Set.new

      results = bookings.map do |booking|
        Thread.new do
          ActiveRecord::Base.connection_pool.with_connection do |connection|
            connections << connection.select_value("SELECT pg_backend_pid()")
            gate.wait
            change.call(booking)
          end
        end
      end.map(&:value)

      assert_equal bookings.size, connections.size, "each booking needs its own connection"
      results
    end
end
