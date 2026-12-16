require "application_system_test_case"

class EmployeeSettingsTest < ApplicationSystemTestCase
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
