require "test_helper"

class DemoLoginTest < ActionDispatch::IntegrationTest
  test "each test login opens the right account without a password" do
    { "office" => "/schedule", "technician" => "/my-visits", "owner" => "/dashboard" }.each do |role, path|
      post "/demo_session", params: { account: role }
      assert_redirected_to "/"

      get path
      assert_response :ok
      assert_select "header", /#{DemoLogin::ACCOUNTS[role]} \(#{role}\)/
    end
  end

  test "the sign-in page offers one test login per role" do
    get "/session/new"

    assert_select "h2", "Explore the demo"
    assert_equal %w[ office technician owner ], css_select("input[name=account]").map { it["value"] }
  end

  test "switching accounts ends the previous session" do
    post "/demo_session", params: { account: "owner" }
    owner_cookie = cookies[:session_id]
    post "/demo_session", params: { account: "technician" }
    assert_empty users(:grace).sessions

    cookies[:session_id] = owner_cookie
    get "/dashboard"
    assert_redirected_to "/session/new"
  end

  test "an altered account value signs nobody in" do
    [ "admin", "grace@example.com", "", nil, [ "owner" ], { role: "owner" } ].each do |account|
      assert_no_difference -> { Session.count } do
        post "/demo_session", params: { account: account }
      end
      assert_redirected_to "/session/new"
    end
  end

  test "a test login can't reach an account whose role has changed" do
    users(:sam).update!(role: "owner")

    assert_no_difference -> { Session.count } do
      post "/demo_session", params: { account: "technician" }
    end
    assert_redirected_to "/session/new"
  end

  test "with test logins off, the buttons and their address are gone" do
    Rails.configuration.x.demo_logins = false

    get "/session/new"
    assert_select "h2", text: "Explore the demo", count: 0
    assert_no_difference -> { Session.count } do
      post "/demo_session", params: { account: "owner" }
    end
    assert_response :not_found
  ensure
    Rails.configuration.x.demo_logins = true
  end
end
