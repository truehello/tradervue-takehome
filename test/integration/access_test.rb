require "test_helper"

class AccessTest < ActionDispatch::IntegrationTest
  # Written out separately from AccessPolicy on purpose, so a mistake there fails here.
  PAGES = {
    "/" => %w[ office technician owner ],
    "/schedule" => %w[ office ],
    "/my-visits" => %w[ technician ],
    "/dashboard" => %w[ owner ]
  }
  PEOPLE = { "office" => :nora, "technician" => :sam, "owner" => :grace }

  PAGES.each do |path, allowed_roles|
    test "#{path} sends a signed-out visitor to sign in, then back" do
      get path
      assert_redirected_to "/session/new"

      sign_in PEOPLE[allowed_roles.first]
      assert_redirected_to path
    end

    PEOPLE.each do |role, person|
      allowed = allowed_roles.include?(role)

      test "#{role} #{allowed ? "can" : "can't"} open #{path} directly" do
        sign_in person
        get path

        assert_response allowed ? :ok : :forbidden
        assert_select "h1", text: "You don't have access to this page", count: allowed ? 0 : 1
      end
    end
  end

  test "each role only sees links to its own pages" do
    { nora: "/schedule", sam: "/my-visits", grace: "/dashboard" }.each do |person, path|
      sign_in person
      get "/"

      assert_equal [ "/", path ], css_select("nav a").map { it["href"] }
    end
  end

  test "adding a role to the sign-in form changes nothing" do
    post "/session", params: { email_address: "sam@example.com", password: "password", role: "owner",
      user: { role: "owner" }, session: { role: "owner" } }

    assert_equal "technician", users(:sam).reload.role
    get "/dashboard"
    assert_response :forbidden
  end

  test "sending a role with a request changes nothing" do
    sign_in :sam

    get "/dashboard", params: { role: "owner", user: { role: "owner" } }, headers: { "X-Role" => "owner" }
    assert_response :forbidden
    cookies[:role] = "owner"
    get "/dashboard"
    assert_response :forbidden
    assert_equal "technician", users(:sam).reload.role
  end

  test "Turbo and JSON requests get the same refusal" do
    sign_in :sam

    get "/dashboard", headers: { "Accept" => "text/vnd.turbo-stream.html, text/html", "Turbo-Frame" => "main" }
    assert_response :forbidden
    get "/dashboard", as: :json
    assert_response :forbidden
  end

  test "the dashboard is read-only" do
    sign_in :grace

    %i[ post put patch delete ].each do |verb|
      public_send verb, "/dashboard"
      assert_response :not_found
    end
  end

  test "a role change applies on the next request, without signing in again" do
    sign_in :grace
    get "/dashboard"
    assert_response :ok

    users(:grace).update!(role: "technician")

    get "/dashboard"
    assert_response :forbidden
  end

  test "an action missing from the rules is refused for everyone" do
    AccessPolicy::ROLES.each_key do |role|
      assert_not AccessPolicy.allows?(User.new(role: role), "payroll", "index")
    end
    assert_not AccessPolicy.allows?(nil, "home", "show")
  end

  test "every page in the app is covered by these tests" do
    public_pages = %w[ /session/new /session /demo_session ]
    routes = Rails.application.routes.routes.reject do |route|
      # Rails' health check and Turbo's blank native-app pages come from those gems and show no app data.
      route.internal || route.defaults[:controller].to_s.start_with?("rails/", "turbo/") || !route.defaults[:controller]
    end
    paths = routes.map { it.path.spec.to_s.delete_suffix("(.:format)") }.uniq

    assert_equal PAGES.keys.sort, (paths - public_pages).sort
  end

  private
    def sign_in(person)
      post "/session", params: { email_address: users(person).email_address, password: "password" }
    end
end
