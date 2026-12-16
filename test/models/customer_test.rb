require "test_helper"

class CustomerTest < ActiveSupport::TestCase
  test "joins the parts into a full name and a one-line address" do
    assert_equal "Ana Demo", customers(:ana).name
    assert_equal "12 Example Street, Victoria, BC", customers(:ana).address
  end

  test "needs every part of the name and address, and a phone number" do
    customer = Customer.new(province: "")

    assert_not customer.valid?
    assert_equal %i[ city first_name last_name phone province street ], customer.errors.attribute_names.sort
  end

  test "the province must be a Canadian province or territory" do
    customers(:ana).province = "WA"
    assert_not customers(:ana).valid?
    customers(:ana).province = "AB"
    assert customers(:ana).valid?
  end

  test "a new customer starts in BC" do
    assert_equal "BC", Customer.new.province
  end

  test "extra spaces are removed" do
    customers(:ana).update!(first_name: " Mary  Ann ", city: " Oak   Bay ")
    assert_equal [ "Mary Ann", "Oak Bay" ], customers(:ana).slice(:first_name, :city).values
  end

  test "search matches a full name, a phone number, and the customer's or a job's address" do
    jobs(:heater).update!(address: "77 Rental Road, Langford, BC")

    { "ana demo" => :ana, "0102" => :ben, "saanich" => :ben, "12 example street, vic" => :ana, "rental" => :ben }.each do |query, person|
      assert_equal [ customers(person) ], Customer.matching(query).to_a, query
    end
    assert_empty Customer.matching("%")
  end
end
