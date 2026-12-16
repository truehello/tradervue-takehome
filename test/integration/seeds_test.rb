require "test_helper"

class SeedsTest < ActionDispatch::IntegrationTest
  setup do
    Visit.delete_all
    Job.delete_all
    Customer.delete_all
    Rails.application.load_seed
  end

  test "has the staff and the situations the demo needs" do
    assert_equal({ "technician" => 8, "office" => 2, "owner" => 1 }, User.active.group(:role).count)

    never_visited = Job.awaiting_booking.where.missing(:visits)
    assert_equal 2, never_visited.count
    assert_equal 1, users(:sam).visits.in_progress.count
    assert users(:priya).visits.scheduled.on_day(Date.current).exists?
    assert Visit.overdue.exists?
    assert Job.awaiting_return.exists?
    assert Visit.canceled.exists?
    assert Job.where.not(closed_at: nil).exists?
    assert_empty users(:sam).visits.on_day(Date.tomorrow), "Sam's next day is free for the booking demo"
  end

  test "adds two former employees and preserves their status on later seed runs" do
    former_employees = User.employees.where(active: false)
    assert_equal({ "technician" => 1, "office" => 1 }, former_employees.group(:role).count)
    assert_not Visit.where(technician_id: former_employees.select(:id)).exists?

    employee = former_employees.technician.sole
    employee.update!(active: true)

    assert_no_difference "User.count" do
      Rails.application.load_seed
    end
    assert employee.reload.active?
    assert_equal 1, former_employees.count
  end

  test "has enough realistic customers to search through, each with a unique phone number from the fictional range" do
    assert_operator Customer.count, :>=, 20
    assert_equal Customer.count, Customer.distinct.count(:phone)
    assert Customer.all.all? { it.phone.match?(/\A250-555-01\d\d\z/) }
    assert_operator Customer.distinct.count(:city), :>=, 5
  end

  test "the past two weeks are busy and finished, and the next two weeks thin out" do
    past = Visit.where(starts_at: 14.days.ago.beginning_of_day...Date.current.beginning_of_day)
    next_week = Visit.scheduled.where(starts_at: Date.tomorrow.beginning_of_day..7.days.from_now.end_of_day)
    week_after = Visit.scheduled.where(starts_at: 8.days.from_now.beginning_of_day..14.days.from_now.end_of_day)

    assert_operator past.completed.count, :>=, 60
    assert_operator next_week.count, :>=, 12
    assert_operator week_after.count, :>=, 3
    assert_operator past.completed.count, :>, 2 * (next_week.count + week_after.count)
    assert_operator next_week.count, :>, week_after.count

    assert_equal User.active.technician.count, past.completed.distinct.count(:technician_id)
    assert past.canceled.exists?
    assert Job.where(id: past.outcome_return_needed.select(:job_id)).where.not(completed_at: nil).exists?, "some repairs took a second visit"
  end

  test "the extra weeks don't crowd the situations the demo points at" do
    assert_equal [ "Patio door sticks" ], Visit.overdue.where(starts_at: ...Date.current.beginning_of_day).map { it.job.title }
    assert_equal [ "Toilet keeps running" ], Job.awaiting_return.map(&:title)
    assert_equal 3, Job.awaiting_booking.count
  end

  test "each job's dates match its visits, whatever time of day the data is loaded" do
    # Before and after the demo day's first visits, and the day before the demo.
    [ [ "2026-12-17 06:00", nil ], [ "2026-12-17 18:00", nil ], [ "2026-12-16 11:00", "2026-12-17" ] ].each do |loaded_at, demo_date|
      travel_to Time.zone.parse(loaded_at) do
        [ Visit, Job, Customer ].each(&:delete_all)
        ENV["DEMO_DATE"] = demo_date
        Rails.application.load_seed

        Job.includes(:visits).where(closed_at: nil).find_each do |job|
          last_visit = job.last_completed_visit
          finished = job.visits.none?(&:active?) && last_visit&.outcome_finished?

          if finished
            assert_equal last_visit.finished_at, job.completed_at, "#{job.title}, loaded #{loaded_at}"
          else
            assert_nil job.completed_at, "#{job.title}, loaded #{loaded_at}"
          end
          assert job.visits.all? { it.starts_at > job.created_at }, "#{job.title} was visited before it was added, loaded #{loaded_at}"
        end
      end
    end
  ensure
    ENV.delete("DEMO_DATE")
  end

  test "works whichever day it's loaded, and adds nothing on Christmas or New Year's Day" do
    [ *Date.new(2026, 12, 14)..Date.new(2026, 12, 20), Date.new(2027, 3, 10) ].each do |day|
      travel_to day.in_time_zone.change(hour: 9) do
        [ Visit, Job, Customer ].each(&:delete_all)
        Rails.application.load_seed

        assert_operator Visit.count, :>, 90, day
        assert_equal 1, Job.awaiting_return.count, day
        assert_empty users(:sam).visits.on_day(Date.tomorrow), day
        [ Date.new(2026, 12, 25), Date.new(2027, 1, 1) ].each { |holiday| assert_empty Visit.on_day(holiday), day }
      end
    end
  end

  test "DEMO_DATE loads the data early, ready for a demo on that day" do
    demo_day = Date.new(2026, 12, 17)
    [ Visit, Job, Customer ].each(&:delete_all)

    travel_to Time.zone.local(2026, 12, 16, 9) do
      ENV["DEMO_DATE"] = "2026-12-17"
      Rails.application.load_seed
    end

    travel_to Time.zone.local(2026, 12, 17, 9) do
      assert_equal [ "Leaking kitchen tap" ], users(:sam).visits.in_progress.on_day(demo_day).map { it.job.title }
      assert_equal [ "Patio door sticks" ], Visit.overdue.map { it.job.title }
      assert_empty users(:sam).visits.on_day(demo_day + 1)
      assert_equal 3, Job.awaiting_booking.count
    end
  ensure
    ENV.delete("DEMO_DATE")
  end

  test "the demo day is busy for every technician without being fully booked" do
    assert_busy_day Date.current
  end

  test "a site that already has the demo data gets the busy day on its next seed, once" do
    demo_day = Date.new(2026, 12, 17)

    travel_to Time.zone.local(2026, 12, 16, 9) do
      [ Visit, Job, Customer ].each(&:delete_all)
      ENV["DEMO_DATE"] = "2026-12-17"
      # What the hosted app was loaded with before the busy day was written.
      %w[ demo_jobs demo_weeks ].each { load Rails.root.join("db/seeds/#{it}.rb") }
      ENV.delete("DEMO_DATE")
      # Someone trying the hosted demo may have booked a time the busy day wants.
      priya = User.find_by!(name: "Priya")
      rival = Job.awaiting_booking.first.visits.create!(technician: priya,
        starts_at: demo_day.in_time_zone.change(hour: 8), ends_at: demo_day.in_time_zone.change(hour: 10))
      existing = Visit.order(:id).map(&:attributes)

      Rails.application.load_seed

      assert_equal existing, Visit.where(id: existing.pluck("id")).order(:id).map(&:attributes)
      assert_equal [ rival ], priya.visits.on_day(demo_day).where(starts_at: ...demo_day.in_time_zone.noon)
      assert_busy_day demo_day
      assert_no_difference(-> { [ Customer.count, Job.count, Visit.count ].sum }) { Rails.application.load_seed }
    end
  ensure
    ENV.delete("DEMO_DATE")
  end

  test "the busy day isn't added once the demo day has passed" do
    travel_to Time.zone.local(2026, 12, 17, 9) do
      [ Visit, Job, Customer ].each(&:delete_all)
      %w[ demo_jobs demo_weeks ].each { load Rails.root.join("db/seeds/#{it}.rb") }
    end

    travel_to Time.zone.local(2026, 12, 18, 9) do
      assert_no_difference(-> { [ Customer.count, Job.count, Visit.count ].sum }) { Rails.application.load_seed }
    end
  end

  test "a failure partway leaves nothing behind, so the next run can try again" do
    [ Visit, Job, Customer ].each(&:delete_all)
    Visit.connection.execute("ALTER TABLE visits ADD CONSTRAINT stop_partway CHECK (notes <> 'Cartridge looks worn.')")

    assert_raises(ActiveRecord::StatementInvalid) { Rails.application.load_seed }
    assert_equal 0, Customer.count
  end

  test "loading the seeds twice adds nothing" do
    assert_no_difference -> { [ User.count, Customer.count, Job.count, Visit.count ].sum } do
      Rails.application.load_seed
    end
  end

  test "every role's pages work with the demo data" do
    { "office" => [ "/schedule", "/customers", *Job.ids.map { "/jobs/#{it}" } ],
      "technician" => [ "/my-visits", *users(:sam).visits.ids.map { "/my-visits/#{it}" } ],
      "owner" => [ "/dashboard", *Job.ids.map { "/job-history/#{it}" } ] }.each do |role, paths|
      post "/demo_session", params: { account: role }
      paths.each do |path|
        get path
        assert_response :ok, path
      end
    end
  end

  private
    def assert_busy_day(date)
      User.active.technician.each do |technician|
        visits = technician.visits.where.not(status: "canceled").on_day(date)
        booked = visits.sum { it.ends_at - it.starts_at }

        assert_operator visits.count, :>=, 2, "#{technician.name} has several visits"
        assert_operator booked, :<=, 8.hours, "#{technician.name} still has free time in the 12-hour booking day"
      end
    end
end
