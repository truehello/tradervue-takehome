require "test_helper"

# Uses real commits on separate database connections, as two office browsers would.
class ConcurrentBookingTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  teardown { Visit.delete_all }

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

  private
    def booking(job, technician: users(:sam), start_time: "10:00")
      Booking.new(visit: job.visits.new, version: job.lock_version, technician_id: technician.id,
        date: Date.tomorrow.iso8601, start_time: start_time, minutes: 120)
    end

    def at_the_same_time(bookings)
      gate = Concurrent::CyclicBarrier.new(bookings.size)
      connections = Concurrent::Set.new

      results = bookings.map do |booking|
        Thread.new do
          ActiveRecord::Base.connection_pool.with_connection do |connection|
            connections << connection.select_value("SELECT pg_backend_pid()")
            gate.wait
            booking.save
          end
        end
      end.map(&:value)

      assert_equal bookings.size, connections.size, "each booking needs its own connection"
      results
    end
end
