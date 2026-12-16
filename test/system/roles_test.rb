require "application_system_test_case"

class RolesTest < ApplicationSystemTestCase
  test "test logins switch between the three roles" do
    visit "/session/new"

    { "technician" => [ "My visits" ], "office" => [ "Schedule", "Customers" ], "owner" => [ "Dashboard" ] }.each do |role, page_names|
      click_button role.humanize
      assert_signed_in_as DemoLogin.find_user(role)
      assert_selector "h1", text: page_names.first
      within("nav") { assert_equal page_names, all("a").map(&:text) }

      sign_out
      assert_current_path "/session/new"
    end
  end

  test "the account menu opens with the keyboard and closes with Escape" do
    sign_in_as "office"
    assert_no_button "Sign out"

    find("header summary").send_keys :enter
    assert_text "Signed in as nora@example.com"
    assert_button "Sign out"

    page.active_element.send_keys :escape
    assert_no_button "Sign out"
    assert_equal "summary", page.active_element.tag_name
  end

  test "a technician opening the dashboard's address is refused" do
    visit "/dashboard"
    assert_current_path "/session/new"
    click_button "Technician"

    assert_current_path "/dashboard"
    assert_selector "h1", exact_text: "You don't have access to this page"
    click_link "Go to your main screen"
    assert_selector "h1", exact_text: "My visits"
  end

  test "adding a role to the form before submitting it doesn't change the role" do
    visit "/session/new"
    page.execute_script(<<~JS)
      const form = document.querySelector("form[action='/session']")
      for (const name of ["role", "user[role]"]) {
        const input = document.createElement("input")
        Object.assign(input, { type: "hidden", name, value: "owner" })
        form.append(input)
      }
    JS
    sign_in users(:sam)

    assert_signed_in_as users(:sam)
    visit "/dashboard"
    assert_selector "h1", exact_text: "You don't have access to this page"
    assert_equal "technician", users(:sam).reload.role
  end
end
