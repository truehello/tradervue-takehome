require "test_helper"

class SeedsTest < ActionDispatch::IntegrationTest
  setup do
    Visit.delete_all
    Job.delete_all
    Customer.delete_all
    Rails.application.load_seed
  end

  test "has the staff and the situations the demo needs" do
    assert_equal({ "technician" => 8, "office" => 2, "owner" => 1 }, User.group(:role).count)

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

  test "has enough realistic customers to search through, each with a unique phone number from the fictional range" do
    assert_operator Customer.count, :>=, 20
    assert_equal Customer.count, Customer.distinct.count(:phone)
    assert Customer.all.all? { it.phone.match?(/\A250-555-01\d\d\z/) }
    assert_operator Customer.distinct.count(:city), :>=, 5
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
end
