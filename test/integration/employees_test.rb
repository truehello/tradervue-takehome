require "test_helper"

class EmployeesTest < ActionDispatch::IntegrationTest
  setup { sign_in users(:grace) }

  test "settings lists office and service employees and omits the owner" do
    get "/settings"

    assert_response :ok
    assert_select "main h1", "Settings"
    assert_select "main li", text: /Nora.*Office/m
    assert_select "main li", text: /Sam.*Service technician/m
    assert_select "main li", text: /Grace/, count: 0
  end

  test "deactivation keeps visit history and removes the technician from new bookings" do
    employee = users(:sam)
    completed = create_visit(on: Date.yesterday)
    completed.start
    completed.finish(outcome: "finished", notes: "Repair finished.")

    assert_no_difference "User.count" do
      patch "/settings/employees/#{employee.id}", params: { employee: { active: "0" } }
    end
    assert_redirected_to "/settings"
    assert_not employee.reload.active?
    assert_equal employee.id, completed.reload.technician_id

    get "/dashboard", params: { date: Date.yesterday.iso8601 }
    assert_select "#day-board section", text: /Sam.*Leaking kitchen tap/m

    sign_in users(:nora)
    get "/schedule", params: { date: Date.tomorrow.iso8601 }
    assert_select "#day-board section", text: /Sam/, count: 0
    get "/bookings/new"
    assert_select "select[name='booking[technician_id]'] option", text: "Sam", count: 0
    get "/technicians/#{employee.id}/availability", as: :json
    assert_response :not_found

    job = jobs(:heater)
    assert_no_difference "Visit.count" do
      post "/jobs/#{job.id}/visits", params: { booking: { technician_id: employee.id, date: Date.tomorrow.iso8601,
        version: job.lock_version, start_time: "10:00", end_time: "12:00" } }
    end
    assert_response :unprocessable_entity
    assert_select "#form-errors", text: /Technician must be chosen/
  end

  test "deactivation revokes current sessions and blocks password and demo sign-ins until reactivation" do
    employee = users(:nora)
    credentials = { email_address: employee.email_address, password: "password" }
    path = "/settings/employees/#{employee.id}"

    open_session do |browser|
      browser.post "/session", params: credentials
      browser.get "/schedule"
      browser.assert_response :ok

      patch path, params: { employee: { active: "0" } }
      assert_redirected_to "/settings"
      browser.get "/schedule"
      browser.assert_redirected_to "/session/new"

      open_session do |login|
        login.post "/session", params: credentials
        login.assert_response :unprocessable_entity
        login.assert_select "[role='alert']", "Email or password is incorrect."

        login.post "/demo_session", params: { account: "office" }
        login.assert_redirected_to "/session/new"
      end
      assert_empty employee.sessions

      patch path, params: { employee: { active: "1" } }
      assert_redirected_to "/settings"
      browser.get "/schedule"
      browser.assert_redirected_to "/session/new"

      browser.post "/session", params: credentials
      browser.get "/schedule"
      browser.assert_response :ok
    end
  end

  test "a technician with a visit in progress cannot be deactivated" do
    employee = users(:sam)
    visit = create_visit(on: Date.yesterday)
    assert visit.start

    patch "/settings/employees/#{employee.id}", params: { employee: { active: "0" } }

    assert_response :unprocessable_entity
    assert employee.reload.active?
    assert visit.reload.in_progress?
  end

  test "the owner creates an office employee who can sign in and later becomes a technician" do
    post "/settings/employees", params: { employee: new_employee }
    assert_redirected_to "/settings"

    employee = User.find_by!(email_address: "riley@example.com")
    open_session do |browser|
      browser.post "/session", params: { email_address: employee.email_address, password: new_employee[:password] }
      browser.get "/schedule"
      browser.assert_response :ok

      patch "/settings/employees/#{employee.id}", params: { employee: { name: "Riley Demo", role: "technician" } }
      assert_redirected_to "/settings"

      browser.get "/schedule"
      browser.assert_response :forbidden
      browser.get "/my-visits"
      browser.assert_response :ok
    end
    assert_equal "Riley Demo", employee.reload.name
  end

  test "employee forms cannot create an owner or target the existing owner" do
    assert_no_difference "User.count" do
      post "/settings/employees", params: { employee: new_employee.merge(role: "owner") }
    end
    assert_response :unprocessable_entity
    assert_select "#form-errors", text: /Choose Office or Service technician/

    owner = users(:grace)
    get "/settings/employees/#{owner.id}/edit"
    assert_response :not_found
    patch "/settings/employees/#{owner.id}", params: { employee: { role: "office", active: "0" } }
    assert_response :not_found
    assert owner.reload.owner?

    patch "/settings/employees/#{users(:nora).id}", params: { employee: { role: "owner" } }
    assert_response :unprocessable_entity
    assert users(:nora).reload.office?
  end

  test "duplicate work emails get a form error and do not overwrite staff" do
    assert_no_difference "User.count" do
      post "/settings/employees", params: { employee: new_employee.merge(email_address: " NORA@EXAMPLE.COM ") }
    end

    assert_response :unprocessable_entity
    assert_select "#form-errors", text: /Email address has already been taken/
    assert_equal "Nora", users(:nora).reload.name
  end

  test "working hours control new bookings and keep visits already assigned" do
    visit = create_visit from: "07:00", to: "08:00"
    tomorrow = Date::DAYNAMES[Date.tomorrow.wday].downcase
    patch "/settings/employees/#{users(:sam).id}", params: { employee: {
      weekly_hours: { tomorrow => { start: "09:00", end: "12:00" } }
    } }
    assert_redirected_to "/settings"

    assert_equal tomorrow_at("07:00"), visit.reload.starts_at
    get "/settings/employees/#{users(:sam).id}/edit"
    assert_select "select[name='employee[weekly_hours][#{tomorrow}][start]'] option[selected][value='09:00']"

    sign_in users(:nora)
    get "/schedule", params: { date: Date.tomorrow.iso8601 }
    assert_select "#day-board section", text: /Sam.*Works 9:00 a.m. to 12:00 p.m./m

    patch "/visits/#{visit.id}", params: { booking: { technician_id: users(:sam).id,
      date: Date.tomorrow.iso8601, version: visit.lock_version, start_time: "08:00", end_time: "09:00" } }
    assert_response :unprocessable_entity
    assert_equal tomorrow_at("07:00"), visit.reload.starts_at

    job = jobs(:heater)
    booking = { technician_id: users(:sam).id, date: Date.tomorrow.iso8601, version: job.lock_version }
    assert_no_difference "Visit.count" do
      post "/jobs/#{job.id}/visits", params: { booking: booking.merge(start_time: "08:00", end_time: "09:00") }
    end
    assert_response :unprocessable_entity
    assert_select "#form-errors", text: /Sam works 9:00 a.m. to 12:00 p.m. on #{tomorrow.humanize}/

    off_day = Date.tomorrow + 1
    assert_no_difference "Visit.count" do
      post "/jobs/#{job.id}/visits", params: { booking: booking.merge(date: off_day.iso8601, start_time: "10:00", end_time: "11:00") }
    end
    assert_response :unprocessable_entity
    assert_select "#form-errors", text: /Sam is off on #{Date::DAYNAMES[off_day.wday]}/

    assert_difference "Visit.count", 1 do
      post "/jobs/#{job.id}/visits", params: { booking: booking.merge(start_time: "09:00", end_time: "12:00") }
    end
    assert_redirected_to "/jobs/#{job.id}"
  end

  test "neither the name nor the hours are saved when a work window is invalid" do
    employee = users(:nora)
    [ { start: "11:00", end: "09:00" }, { start: "09:15", end: "12:00" }, { start: "08:00", end: "" } ].each do |hours|
      patch "/settings/employees/#{employee.id}", params: { employee: {
        name: "Nora Demo", weekly_hours: { monday: hours }
      } }

      assert_response :unprocessable_entity
      assert_select "#form-errors", text: /Monday/
      assert_equal "Nora", employee.reload.name
    end
  end

  test "a technician can move to office after their active visits are resolved and keeps their visit history" do
    employee = users(:sam)
    visit = create_visit
    path = "/settings/employees/#{employee.id}"
    office_role = { employee: { role: "office" } }

    patch path, params: office_role
    assert_response :unprocessable_entity
    assert_select "#form-errors", text: /Reassign, cancel, or finish/
    assert employee.reload.technician?

    visit.cancel
    completed = create_visit(on: Date.yesterday)
    completed.start
    completed.finish(outcome: "finished", notes: "Repair finished.")
    patch path, params: office_role
    assert_redirected_to "/settings"
    assert employee.reload.office?

    get "/dashboard", params: { date: Date.yesterday.iso8601 }
    assert_select "#day-board section", text: /Sam.*Leaking kitchen tap/m
    assert_equal employee.id, completed.reload.technician_id
  end

  private
    def sign_in(user, password: "password")
      post "/session", params: { email_address: user.email_address, password: password }
    end

    def new_employee
      { name: "Riley", email_address: "riley@example.com", role: "office", password: "fictional-starter-password" }
    end
end
