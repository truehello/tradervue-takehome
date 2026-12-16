require "test_helper"

class HealthCheckTest < ActionDispatch::IntegrationTest
  test "reports application health without a business payload" do
    get "/up"

    assert_response :ok
    assert_dom "body:empty", count: 1
  end
end
