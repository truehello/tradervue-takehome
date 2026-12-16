require "test_helper"

class AccessTest < ActionDispatch::IntegrationTest
  # Every route, written out separately from AccessPolicy on purpose, so a mistake there fails here.
  EVERYONE = %w[ office technician owner ]
  ROUTES = {
    "GET /" => EVERYONE,
    "DELETE /session" => EVERYONE,
    "GET /schedule" => %w[ office ],
    "GET /customers" => %w[ office ],
    "POST /customers" => %w[ office ],
    "GET /customers/new" => %w[ office ],
    "GET /customers/:id" => %w[ office ],
    "GET /customers/:id/edit" => %w[ office ],
    "PATCH /customers/:id" => %w[ office ],
    "GET /bookings/new" => %w[ office ],
    "POST /bookings" => %w[ office ],
    "GET /jobs/:id" => %w[ office ],
    "GET /jobs/:id/edit" => %w[ office ],
    "PATCH /jobs/:id" => %w[ office ],
    "GET /jobs/:job_id/closure/new" => %w[ office ],
    "POST /jobs/:job_id/closure" => %w[ office ],
    "GET /jobs/:job_id/visits/new" => %w[ office ],
    "POST /jobs/:job_id/visits" => %w[ office ],
    "GET /visits/:id/edit" => %w[ office ],
    "PATCH /visits/:id" => %w[ office ],
    "POST /visits/:visit_id/cancellation" => %w[ office ],
    "GET /technicians/:technician_id/availability" => %w[ office ],
    "GET /my-visits" => %w[ technician ],
    "GET /my-visits/:id" => %w[ technician ],
    "PATCH /my-visits/:id" => %w[ technician ],
    "PATCH /my-visits/:id/start" => %w[ technician ],
    "PATCH /my-visits/:id/finish" => %w[ technician ],
    "GET /dashboard" => %w[ owner ],
    "GET /settings" => %w[ owner ],
    "GET /settings/employees/new" => %w[ owner ],
    "POST /settings/employees" => %w[ owner ],
    "GET /settings/employees/:id/edit" => %w[ owner ],
    "PATCH /settings/employees/:id" => %w[ owner ],
    "GET /job-history/:id" => %w[ owner ]
  }
  PUBLIC_ROUTES = [ "GET /session/new", "POST /session", "POST /demo_session" ]
  PEOPLE = { "office" => :nora, "technician" => :sam, "owner" => :grace }

  ROUTES.each do |route, allowed_roles|
    test "#{route} needs a sign-in" do
      request_route route
      assert_redirected_to "/session/new"

      if route.start_with?("GET")
        sign_in PEOPLE[allowed_roles.first]
        assert_redirected_to path_for(route)
      end
    end

    PEOPLE.each do |role, person|
      allowed = allowed_roles.include?(role)

      test "#{role} #{allowed ? "can" : "can't"} use #{route}" do
        sign_in person
        request_route route

        if allowed
          assert_not_includes [ 403, 404, 500 ], response.status
        else
          assert_response :forbidden
          assert_select "h1", text: "You don't have access to this page"
        end
      end
    end
  end

  test "each role only sees links to its own pages" do
    { nora: %w[ /schedule /customers ], sam: %w[ /my-visits ], grace: %w[ /dashboard /settings ] }.each do |person, paths|
      sign_in person
      get paths.first

      assert_equal paths, css_select("nav a").map { it["href"] }
    end
  end

  test "signing in leads each role straight to its main screen" do
    { nora: "/schedule", sam: "/my-visits", grace: "/dashboard" }.each do |person, path|
      sign_in person
      follow_redirect!
      assert_redirected_to path

      follow_redirect!
      assert_response :ok
      assert_select "a, button", text: /health check/i, count: 0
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

  test "every route in the app is covered by these tests" do
    routes = Rails.application.routes.routes.reject do |route|
      # Rails' health check and Turbo's blank native-app pages come from those gems and show no app data.
      route.internal || route.defaults[:controller].to_s.start_with?("rails/", "turbo/") || !route.defaults[:controller]
    end
    # PUT runs the same action as PATCH.
    names = routes.map { "#{it.verb} #{it.path.spec.to_s.delete_suffix("(.:format)")}" }.reject { it.start_with?("PUT ") }

    assert_equal (ROUTES.keys + PUBLIC_ROUTES).sort, names.sort
  end

  private
    def sign_in(person)
      post "/session", params: { email_address: users(person).email_address, password: "password" }
    end

    def request_route(route)
      public_send route.split.first.downcase, path_for(route)
    end

    def path_for(route)
      route.split.last.sub(%r{/customers/:\w+}, "/customers/#{customers(:ana).id}")
        .sub(%r{/jobs/:\w+}, "/jobs/#{jobs(:tap).id}").sub(%r{/job-history/:\w+}, "/job-history/#{jobs(:tap).id}")
        .sub(%r{/technicians/:\w+}, "/technicians/#{users(:sam).id}")
        .sub(%r{/employees/:\w+}, "/employees/#{users(:nora).id}").sub(%r{visits/:\w+}) { "visits/#{visit.id}" }
    end

    def visit
      @visit ||= create_visit
    end
end
