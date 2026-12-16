ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Sign-in attempts are counted in the cache, so start each test from zero.
    setup { Rails.cache.clear }

    # A time on the next day, in Victoria time, so it can always be booked.
    def tomorrow_at(clock)
      Time.zone.parse("#{Date.tomorrow} #{clock}")
    end

    # Saves a visit directly. Pass times in the past to set up work already under way.
    def create_visit(job: jobs(:tap), technician: users(:sam), from: "10:00", to: "12:00", on: Date.tomorrow, **attributes)
      Visit.create!(job: job, technician: technician, starts_at: Time.zone.parse("#{on} #{from}"),
        ends_at: Time.zone.parse("#{on} #{to}"), **attributes)
    end
  end
end
