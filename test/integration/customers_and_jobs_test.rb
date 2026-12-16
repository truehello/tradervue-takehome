require "test_helper"

class CustomersAndJobsTest < ActionDispatch::IntegrationTest
  setup { post "/session", params: { email_address: "nora@example.com", password: "password" } }

  test "the office adds a customer and a job" do
    post "/customers", params: { customer: { name: " Cleo Test ", phone: "250-555-0199" } }
    customer = Customer.find_by!(name: "Cleo Test")
    assert_redirected_to "/customers/#{customer.id}"

    post "/bookings", params: { schedule_later: "1",
      job: { customer_id: customer.id, title: "Blocked drain", address: "5 Test Road", description: "Slow" } }
    job = customer.jobs.sole
    assert_redirected_to "/jobs/#{job.id}"

    follow_redirect!
    assert_select "h1", "Blocked drain"
    assert_select "main", /Cleo Test.*250-555-0199.*5 Test Road/m
  end

  test "a customer added while booking a job is chosen when the form comes back" do
    get "/customers/new", params: { for: "booking" }
    assert_select "form input[name=for][value=booking]"

    post "/customers", params: { for: "booking", customer: { name: "", phone: "" } }
    assert_select "form input[name=for][value=booking]"
    post "/customers", params: { for: "booking", customer: { name: "Cleo Test", phone: "250-555-0199" } }

    customer = Customer.find_by!(name: "Cleo Test")
    assert_redirected_to "/bookings/new?customer_id=#{customer.id}"
    follow_redirect!
    assert_select "select[name='job[customer_id]'] option[selected]", "Cleo Test"
  end

  test "the return address after adding a customer can't be set to another site" do
    post "/customers", params: { for: "https://example.com", customer: { name: "Cleo Test", phone: "250-555-0199" } }

    assert_redirected_to "/customers/#{Customer.find_by!(name: "Cleo Test").id}"
  end

  test "missing details are explained beside the form" do
    assert_no_difference -> { Customer.count } do
      post "/customers", params: { customer: { name: "", phone: "" } }
    end
    assert_response :unprocessable_entity
    assert_select "[role=alert] li", "Name can't be blank"
    assert_select "[role=alert] li", "Phone can't be blank"

    assert_no_difference -> { Job.count } do
      post "/bookings", params: { schedule_later: "1", job: { customer_id: "", title: "", address: "", description: "" } }
    end
    assert_response :unprocessable_entity
    assert_select "[role=alert] li", "Customer must be chosen"
    assert_select "[role=alert] li", "Service can't be blank"
    assert_select "[role=alert] li", "Address can't be blank"
  end

  test "the office updates customer and job details" do
    patch "/customers/#{customers(:ana).id}", params: { customer: { phone: "250-555-0155" } }
    assert_equal "250-555-0155", customers(:ana).reload.phone

    patch "/jobs/#{jobs(:tap).id}", params: { job: { address: "99 New Place", lock_version: jobs(:tap).lock_version } }
    assert_equal "99 New Place", jobs(:tap).reload.address
  end

  test "an old job form can't overwrite a coworker's change" do
    old_version = jobs(:tap).lock_version
    jobs(:tap).update!(description: "Coworker's note")

    patch "/jobs/#{jobs(:tap).id}", params: { job: { description: "Old form", lock_version: old_version } }

    assert_response :conflict
    assert_select "[role=alert]", /Someone else changed this job/
    assert_equal "Coworker's note", jobs(:tap).reload.description
  end

  test "forms can't move a job to another customer or mark it complete" do
    patch "/jobs/#{jobs(:tap).id}", params: { job: { title: "Tap", customer_id: customers(:ben).id, completed_at: Time.current } }

    assert_equal customers(:ana), jobs(:tap).reload.customer
    assert_nil jobs(:tap).completed_at
  end

  test "customer search finds names and phone numbers, and treats % as text" do
    get "/customers", params: { query: "ana" }
    assert_select "main li", 1

    get "/customers", params: { query: "0102" }
    assert_select "main li", /Ben Sample/

    get "/customers", params: { query: "%" }
    assert_select "main li", 0
  end

  test "the customer list shows each person's latest service address, and finds people by address" do
    customers(:ana).jobs.create!(title: "Drain", address: "9 Newest Road", created_at: 1.day.from_now)

    get "/customers"
    assert_select "main li", /Ana Demo.*9 Newest Road/m

    # An older job's address still finds the customer.
    get "/customers", params: { query: "12 example" }
    assert_select "main li", 1
    assert_select "main li", /Ana Demo/
  end

  test "customer details stay out of request logs" do
    filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)
    private_details = { "customer" => { "name" => "Ana", "phone" => "250" },
      "job" => { "address" => "12 Example", "description" => "Side door", "title" => "Tap" },
      "visit" => { "notes" => "Gate code" }, "closure" => { "reason" => "Moved away" }, "query" => "Ana" }

    filtered = filter.filter(private_details)

    assert_equal [ "[FILTERED]" ], filtered.values.flat_map { it.is_a?(Hash) ? it.values : it }.uniq
  end
end
