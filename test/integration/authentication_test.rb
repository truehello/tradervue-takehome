require "test_helper"

class AuthenticationTest < ActionDispatch::IntegrationTest
  setup { @sam = users(:sam) }

  test "a signed-out visitor is sent to sign in" do
    get "/"

    assert_redirected_to "/session/new"
  end

  test "the right password signs in, with a cookie JavaScript can't read" do
    assert_difference -> { @sam.sessions.count }, 1 do
      sign_in
    end

    assert_redirected_to "/"
    cookie = session_cookie_header
    assert_match(/httponly/i, cookie)
    assert_match(/samesite=lax/i, cookie)
    get "/my-visits"
    assert_response :ok
  end

  test "a wrong password and an unknown email get the same answer" do
    [ @sam.email_address, "nobody@example.com" ].each do |email|
      assert_no_difference -> { Session.count } do
        sign_in email: email, password: "wrong"
      end

      assert_response :unprocessable_entity
      assert_select "[role=alert]", "Email or password is incorrect."
      assert_select "input[name=email_address][value=?]", email
      assert_select "input[name=password][value]", count: 0
    end
  end

  test "malformed credentials are rejected without an error page" do
    post "/session"
    assert_response :unprocessable_entity

    post "/session", params: { email_address: [ "sam@example.com" ], password: { a: "b" } }
    assert_response :unprocessable_entity
  end

  test "the eleventh attempt within three minutes is refused, even with the right password" do
    10.times do
      sign_in password: "wrong"
      assert_response :unprocessable_entity
    end

    assert_no_difference -> { Session.count } do
      sign_in
    end
    assert_response :too_many_requests
    assert_select "[role=alert]", "Too many sign-in attempts. Wait three minutes and try again."

    travel 3.minutes + 1.second
    sign_in
    assert_redirected_to "/"
  end

  test "a copied cookie stops working after sign-out" do
    sign_in
    copied_cookie = cookies[:session_id]
    get "/my-visits"
    assert_response :ok

    delete "/session"
    assert_redirected_to "/session/new"
    assert_empty @sam.sessions

    cookies[:session_id] = copied_cookie
    get "/my-visits"
    assert_redirected_to "/session/new"
  end

  test "signing out leaves the same person's other browser signed in" do
    sign_in
    phone = open_session
    phone.post "/session", params: { email_address: @sam.email_address, password: "password" }

    delete "/session"

    phone.get "/my-visits"
    phone.assert_response :ok
  end

  test "a session ends 12 hours after sign-in, even if it is in use" do
    sign_in
    travel 11.hours + 59.minutes
    get "/my-visits"
    assert_response :ok

    travel 2.minutes
    get "/my-visits"
    assert_redirected_to "/session/new"
  end

  test "the server enforces expiry without relying on the cookie's own date" do
    sign_in
    @sam.sessions.update_all(created_at: 12.hours.ago - 1.second)

    get "/my-visits"

    assert_redirected_to "/session/new"
  end

  test "signing in clears that person's expired sessions" do
    @sam.sessions.create!(created_at: 13.hours.ago)
    current = @sam.sessions.create!

    sign_in

    assert_equal 2, @sam.sessions.count
    assert Session.exists?(current.id)
  end

  test "signing in starts a fresh Rails session" do
    get "/my-visits"
    before = session.id.to_s
    assert_predicate before, :present?

    sign_in

    assert_not_equal before, session.id.to_s
  end

  test "an altered session cookie is rejected" do
    sign_in
    cookies[:session_id] = "#{cookies[:session_id]}x"

    get "/my-visits"

    assert_redirected_to "/session/new"
  end

  test "the sign-in page and signed-in pages tell the browser not to store them" do
    get "/session/new"
    assert_equal "no-store", response.headers["cache-control"]

    sign_in
    get "/my-visits"
    assert_equal "no-store", response.headers["cache-control"]
  end

  test "a sign-out request from a signed-out browser doesn't become the next destination" do
    delete "/session"
    assert_redirected_to "/session/new"

    sign_in
    assert_redirected_to "/"
  end

  test "forged sign-in and sign-out requests are refused" do
    with_forgery_protection do
      assert_no_difference -> { Session.count } do
        sign_in
      end
      assert_response :unprocessable_entity

      get "/session/new"
      token = css_select("form input[name=authenticity_token]").first["value"]
      post "/session", params: { email_address: @sam.email_address, password: "password", authenticity_token: token }
      assert_redirected_to "/"

      assert_no_difference -> { Session.count } do
        delete "/session"
      end
      assert_response :unprocessable_entity
      get "/my-visits"
      assert_response :ok
    end
  end

  test "there is no public sign-up or password recovery" do
    %w[ /signup /sign_up /users/new /registration/new /passwords/new ].each do |path|
      get path
      assert_response :not_found
    end

    get "/session/new"
    assert_select "a", count: 0
  end

  private
    def sign_in(email: @sam.email_address, password: "password")
      post "/session", params: { email_address: email, password: password }
    end

    def session_cookie_header
      Array(response.headers["set-cookie"]).flat_map(&:lines).find { it.start_with?("session_id=") }
    end

    # Rails turns this check off in tests, so turn it on to prove it works.
    def with_forgery_protection
      ActionController::Base.allow_forgery_protection = true
      yield
    ensure
      ActionController::Base.allow_forgery_protection = false
    end
end
