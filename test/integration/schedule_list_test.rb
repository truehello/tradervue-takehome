require "test_helper"

class ScheduleListTest < ActionDispatch::IntegrationTest
  setup { post "/session", params: { email_address: "nora@example.com", password: "password" } }

  test "lists the day's visits from every technician in time order, without canceled ones" do
    create_visit job: jobs(:heater), technician: users(:priya), from: "13:00", to: "15:00"
    create_visit from: "8:00", to: "9:00"
    create_visit(from: "10:00", to: "11:00").cancel
    create_visit on: Date.tomorrow + 1

    get "/schedule", params: { date: Date.tomorrow, view: "list" }

    assert_select "#day-list li", 2
    assert_select "#day-list li:first-child", /8:00 a\.m\. to 9:00 a\.m\..*Leaking kitchen tap.*Ana Demo.*12 Example Street.*Sam.*Scheduled/m
    assert_select "#day-list li:last-child", /1:00 p\.m\. to 3:00 p\.m\..*No hot water.*Ben Sample.*Priya/m
    assert_select "#day-list a[href=?]", "/jobs/#{jobs(:tap).id}"
    assert_select "#day-list li span.rounded-full svg[aria-hidden=true]", 2
    assert_select "#day-total", "2 visits"
    assert_select "#day-board", 0
    assert_select "#queue"
  end

  test "a day with no visits says so" do
    get "/schedule", params: { view: "list" }

    assert_select "#day-list li", 0
    assert_select "main", /No visits booked for this day/
  end

  test "switching views keeps the date, and changing the date keeps the view" do
    get "/schedule", params: { date: "2027-03-10", view: "list" }

    assert_select "[aria-label='Schedule view'] a[aria-current=true]", "List"
    assert_equal({ "date" => "2027-03-10" }, query_of("Timeline"))
    assert_equal({ "date" => "2027-03-09", "view" => "list" }, query_of("Previous day"))
    assert_equal({ "date" => "2027-03-11", "view" => "list" }, query_of("Next day"))
    assert_equal({ "view" => "list" }, query_of("Today"))
    assert_select "form[action='/schedule'] input[type=hidden][name=view][value=list]"
  end

  test "the timeline is the default, including for an unknown view" do
    [ nil, "calendar", [ "list" ], { a: "list" } ].each do |view|
      get "/schedule", params: { view: view, date: "2027-03-10" }.compact

      assert_select "#day-board"
      assert_select "#day-list", 0
      assert_select "[aria-label='Schedule view'] a[aria-current=true]", "Timeline"
      assert_equal({ "date" => "2027-03-11" }, query_of("Next day"))
    end
  end

  private
    def query_of(label)
      link = css_select("main a").find { (it["aria-label"] || it.text).strip == label }
      Rack::Utils.parse_nested_query(URI(link["href"]).query)
    end
end
