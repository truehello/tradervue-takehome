require "test_helper"

class CustomersAndJobsTest < ActionDispatch::IntegrationTest
  setup { post "/session", params: { email_address: "nora@example.com", password: "password" } }

  test "the office adds a customer and a job" do
    post "/customers", params: { customer: { first_name: " Cleo ", last_name: "Test", phone: "250-555-0199", street: "5 Test Road", city: "Sidney", province: "BC" } }
    customer = Customer.find_by!(last_name: "Test")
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

    post "/customers", params: { for: "booking", customer: { first_name: "", last_name: "", phone: "", street: "", city: "", province: "" } }
    assert_select "form input[name=for][value=booking]"
    post "/customers", params: { for: "booking", customer: { first_name: "Cleo", last_name: "Test", phone: "250-555-0199", street: "5 Test Road", city: "Sidney", province: "BC" } }

    customer = Customer.find_by!(last_name: "Test")
    assert_redirected_to "/bookings/new?customer_id=#{customer.id}"
    follow_redirect!
    assert_select "select[name='job[customer_id]'] option[selected]", "Cleo Test"
  end

  test "the return address after adding a customer can't be set to another site" do
    post "/customers", params: { for: "https://example.com", customer: { first_name: "Cleo", last_name: "Test", phone: "250-555-0199", street: "5 Test Road", city: "Sidney", province: "BC" } }

    assert_redirected_to "/customers/#{Customer.find_by!(last_name: "Test").id}"
  end

  test "missing details are explained beside the form" do
    assert_no_difference -> { Customer.count } do
      post "/customers", params: { customer: { first_name: "", last_name: "", phone: "", street: "", city: "", province: "" } }
    end
    assert_response :unprocessable_entity
    [ "First name", "Last name", "Phone", "Street", "City" ].each do |field|
      assert_select "[role=alert] li", "#{field} can't be blank"
    end
    assert_select "[role=alert] li", "Province must be chosen from the list"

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

  test "customer pages show the full name and address" do
    get "/customers"
    assert_select "main li", /Ana Demo\s+12 Example Street, Victoria, BC\s+250-555-0101/

    get "/customers/#{customers(:ana).id}"
    assert_select "h1", "Ana Demo"
    assert_select "main", /12 Example Street, Victoria, BC/
  end

  test "moving a customer leaves the address on their earlier jobs alone" do
    patch "/customers/#{customers(:ana).id}", params: { customer: { street: "1 New Street", city: "Colwood" } }

    assert_equal "1 New Street, Colwood, BC", customers(:ana).reload.address
    assert_equal "12 Example Street, Victoria", jobs(:tap).reload.address
  end

  test "customer details stay out of request logs" do
    filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)
    private_details = { "customer" => { "first_name" => "Ana", "last_name" => "Demo", "phone" => "250", "street" => "12 Example", "city" => "Victoria" },
      "job" => { "address" => "12 Example", "description" => "Side door", "title" => "Tap" },
      "visit" => { "notes" => "Gate code" }, "closure" => { "reason" => "Moved away" }, "query" => "Ana" }

    filtered = filter.filter(private_details)

    assert_equal [ "[FILTERED]" ], filtered.values.flat_map { it.is_a?(Hash) ? it.values : it }.uniq
  end
end
