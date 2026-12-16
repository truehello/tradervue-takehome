require "application_system_test_case"

class SignInTest < ApplicationSystemTestCase
  test "signs in with the keyboard" do
    visit "/"

    assert_selector "h1", exact_text: "Sign in"
    assert_equal "email_address", page.active_element[:id]
    page.active_element.send_keys "sam@example.com", :tab
    assert_equal "password", page.active_element[:id]
    assert_not_equal "none", page.active_element.style("outline-style")["outline-style"]
    page.active_element.send_keys "password", :enter

    assert_text "Signed in as sam@example.com"
    assert_current_path "/my-visits"
  end

  test "a wrong password shows an error and keeps the email" do
    visit "/session/new"
    sign_in users(:sam), password: "wrong"

    assert_selector "[role=alert]", exact_text: "Email or password is incorrect."
    assert_field "Email", with: "sam@example.com"
    assert_field "Password", with: ""
  end

  test "too many attempts are refused in the browser" do
    visit "/session/new"
    10.times { post_wrong_password }
    sign_in users(:sam)

    assert_selector "[role=alert]", text: "Too many sign-in attempts."
    visit "/"
    assert_current_path "/session/new"
  end

  test "after sign-out, neither Back nor a copied cookie opens the app" do
    sign_in users(:sam)
    assert_text "Signed in as sam@example.com"
    copied_cookie = page.driver.browser.manage.cookie_named("session_id")
    assert copied_cookie[:http_only]

    click_button "Sign out"
    assert_current_path "/session/new"
    assert_selector "h1", exact_text: "Sign in"

    # Mark this page, then wait for Back to replace it before checking what's shown.
    page.execute_script("document.documentElement.id = 'signed-out-page'")
    page.go_back
    assert_no_selector "html#signed-out-page"
    assert_current_path "/session/new"
    assert_selector "h1", exact_text: "Sign in"
    assert_no_text "Signed in as"

    page.driver.browser.manage.add_cookie(name: "session_id", value: copied_cookie[:value], path: "/")
    visit "/"
    assert_current_path "/session/new"
    assert_no_text "Signed in as"
  end

  private
    # Counts as one attempt from this browser without refilling the form ten times.
    def post_wrong_password
      page.evaluate_async_script(<<~JS)
        const done = arguments[0]
        fetch("/session", { method: "POST", body: new URLSearchParams({ email_address: "sam@example.com", password: "wrong" }) })
          .then(response => done(response.status))
      JS
    end
end
