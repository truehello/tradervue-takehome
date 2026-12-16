require "application_system_test_case"

class EmployeeSettingsTest < ApplicationSystemTestCase
  test "the employee table is centered on desktop and mobile" do
    sign_in_as "owner"
    open_page "Settings"

    [ 1200, 390 ].each do |width|
      page.current_window.resize_to(width, 844)
      table = find("main .rows").native.rect
      viewport_width = page.evaluate_script("document.documentElement.clientWidth")
      assert_operator table.x, :>, 0
      assert_in_delta table.x, viewport_width - table.x - table.width, 1
    end
  ensure
    page.current_window.resize_to(1200, 800)
  end

  test "the owner enters employee hours using labeled controls and can correct an invalid window" do
    sign_in_as "owner"
    find_link("Dashboard").send_keys :tab
    assert_equal "Settings", page.active_element.text
    assert_equal "solid", page.active_element.style("outline-style")["outline-style"]
    page.active_element.send_keys :enter
    click_link "Add employee"

    fill_in "Full name", with: "Riley Demo"
    fill_in "Work email", with: "riley@example.com"
    select "Service technician", from: "Role"
    fill_in "Initial password", with: "fictional-demo-password"
    select "11:00 a.m.", from: "Monday start"
    select "9:00 a.m.", from: "Monday end"
    click_button "Save employee"

    assert_selector "#form-errors[role='alert']", text: "Monday's end time must be after its start time."
    assert_field "Full name", with: "Riley Demo"
    assert_field "Initial password", with: ""
    fill_in "Initial password", with: "fictional-demo-password"
    select "5:00 p.m.", from: "Monday end"
    click_button "Save employee"

    assert_current_path "/settings"
    assert_selector "[role='status']", text: "Employee added."
    click_link "Riley Demo"
    assert_selector :select, "Monday start", selected: "11:00 a.m."
    assert_selector :select, "Monday end", selected: "5:00 p.m."
    select "Office", from: "Role"
    select "Off", from: "Monday start"
    select "Off", from: "Monday end"
    click_button "Save employee"
    assert_selector "main li", text: /Riley Demo.*Office/m

    click_link "Riley Demo"
    assert_selector :select, "Monday start", selected: "Off"
    assert_selector :select, "Monday end", selected: "Off"
    page.current_window.resize_to(390, 844)
    assert_operator page.evaluate_script("document.documentElement.scrollWidth"), :<=, page.evaluate_script("window.innerWidth")
  ensure
    page.current_window.resize_to(1200, 800)
  end

  test "the owner can hide, show, and reactivate a former employee" do
    sign_in_as "owner"
    open_page "Settings"
    click_link "Nora"

    within("form .card", match: :first) { assert_selector "span", exact_text: "Active" }
    assert_no_selector "h2", exact_text: "Employment status"
    footer = find(".form-actions")
    within(footer) do
      action = find_button "Deactivate employee"
      assert_equal footer.native.location.x, action.native.location.x
      assert_equal "rgba(0, 0, 0, 0)", action.style("background-color")["background-color"]
    end

    confirmation = "Deactivate Nora? They will be signed out and unable to sign in until reactivated."
    find_field("Sunday end").send_keys :tab
    assert_equal "Deactivate employee", page.active_element.text
    assert_equal "solid", page.active_element.style("outline-style")["outline-style"]
    dismiss_confirm(confirmation) { page.active_element.send_keys :enter }
    assert_current_path edit_employee_path(users(:nora))
    assert users(:nora).reload.active?

    fill_in "Full name", with: "Nora Draft"
    accept_confirm(confirmation) { click_button "Deactivate employee" }

    assert_current_path "/settings"
    assert_selector "[role='status']", text: "Employee deactivated."
    assert_equal "Nora", users(:nora).reload.name
    assert_no_link "Nora"
    assert_link "Sam"

    assert_selector "button[role='switch'][aria-checked='false']", text: "Show inactive employees"
    find_link("Add employee").send_keys :tab
    assert_equal "Show inactive employees", page.active_element.text
    assert_equal "solid", page.active_element.style("outline-style")["outline-style"]
    page.active_element.send_keys :space

    assert_selector "button[role='switch'][aria-checked='true']"
    assert_selector "main li", text: /Nora.*Inactive/m
    assert_link "Sam"
    click_button "Show inactive employees"
    assert_selector "button[role='switch'][aria-checked='false']"
    assert_no_link "Nora"

    click_button "Show inactive employees"
    click_link "Nora"
    within("form .card", match: :first) { assert_selector "span", exact_text: "Inactive" }
    within(".form-actions") { click_button "Reactivate employee" }
    assert_selector "[role='status']", text: "Employee reactivated."
    assert_selector "main li", text: /Nora.*Office/m
    assert_no_selector "main li", text: /Nora.*Inactive/m
  end

  test "the owner sees what to do when a technician still has a scheduled visit" do
    create_visit
    sign_in_as "owner"
    open_page "Settings"
    click_link "Sam"
    accept_confirm { click_button "Deactivate employee" }

    assert_selector "#form-errors[role='alert']", text: "Reassign, cancel, or finish this technician's active visits before deactivating them."
    assert_button "Deactivate employee"
  end

  test "office and service staff cannot open settings by its address" do
    %w[ office technician ].each do |role|
      sign_in_as role
      assert_no_link "Settings"
      visit "/settings"
      assert_selector "h1", exact_text: "You don't have access to this page"
      sign_out
      assert_current_path "/session/new"
    end
  end
end
