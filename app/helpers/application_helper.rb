module ApplicationHelper
  STATUS_STYLES = {
    "scheduled" => "border-blue-200 bg-blue-50 text-blue-950",
    "in_progress" => "border-amber-300 bg-amber-50 text-amber-950",
    "completed" => "border-emerald-200 bg-emerald-50 text-emerald-950",
    "canceled" => "border-slate-300 bg-slate-100 text-slate-700"
  }.freeze
  STATUS_DOTS = {
    "scheduled" => "bg-blue-500",
    "in_progress" => "bg-amber-500",
    "completed" => "bg-emerald-500",
    "canceled" => "bg-slate-500"
  }.freeze

  AVATAR_STYLES = [
    "bg-indigo-100 text-indigo-800", "bg-orange-100 text-orange-800", "bg-emerald-100 text-emerald-800",
    "bg-purple-100 text-purple-800", "bg-sky-100 text-sky-800", "bg-rose-100 text-rose-800"
  ].freeze

  # Each menu page with its action, the controllers in that section (its own first), and an icon.
  MENU = [
    [ "Schedule", :schedule_path, "show", %w[ schedules bookings jobs visits closures ], "calendar" ],
    [ "Customers", :customers_path, "index", %w[ customers ], "users" ],
    [ "My visits", :my_visits_path, "index", %w[ my_visits ], "route" ],
    [ "Dashboard", :dashboard_path, "show", %w[ dashboards job_histories ], "chart" ]
  ].freeze

  # Outline icons drawn on a 24 by 24 grid.
  ICONS = {
    "calendar" => "M8 2v4M16 2v4M3 10h18M5 4h14a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2zM8 14h.01M12 14h.01M16 14h.01M8 18h.01M12 18h.01",
    "users" => "M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM22 21v-2a4 4 0 0 0-3-3.87M16 3.13a4 4 0 0 1 0 7.75",
    "route" => "M3 11l19-9-9 19-2-8-8-2z",
    "chart" => "M4 21V10h4v11zM10 21V3h4v18zM16 21v-7h4v7z",
    "clock" => "M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20zM12 6v6l4 2",
    "search" => "M11 19a8 8 0 1 0 0-16 8 8 0 0 0 0 16zM21 21l-4.35-4.35",
    "inbox" => "M22 12h-6l-2 3h-4l-2-3H2M5.45 5.11L2 12v6a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2v-6l-3.45-6.89A2 2 0 0 0 16.76 4H7.24a2 2 0 0 0-1.79 1.11z",
    "list" => "M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01",
    "plus" => "M5 12h14M12 5v14",
    "left" => "M15 18l-6-6 6-6",
    "right" => "M9 18l6-6-6-6",
    "down" => "M6 9l6 6 6-6",
    "back" => "M19 12H5M12 19l-7-7 7-7"
  }.freeze

  # The pages in the menu that this person's role can open. The first is where they land after signing in.
  def menu_pages
    MENU.filter_map do |label, path, action, controllers, icon|
      [ label, public_send(path), controllers, icon ] if allowed_to?(controllers.first, action)
    end
  end

  # Decorative, so screen readers skip it. Give any icon-only control its own label.
  def icon(name, css = "size-5")
    tag.svg tag.path(d: ICONS.fetch(name)), class: "shrink-0 #{css}", viewBox: "0 0 24 24", fill: "none", stroke: "currentColor",
      "stroke-width": 2, "stroke-linecap": "round", "stroke-linejoin": "round", aria: { hidden: true }
  end

  # A circle with the person's initials. Their name is always written beside it.
  def avatar(person)
    initials = person.name.split.first(2).map(&:first).join.upcase
    tag.span initials, aria: { hidden: true },
      class: "flex size-9 shrink-0 items-center justify-center rounded-full text-xs font-bold #{AVATAR_STYLES[person.id % AVATAR_STYLES.size]}"
  end

  def status_pill(text, status = nil)
    tag.span class: "inline-flex shrink-0 items-center gap-2 rounded-full border px-3 py-1 text-xs font-semibold #{STATUS_STYLES.fetch(status, "border-transparent bg-slate-100 text-slate-700")}" do
      tag.span(class: "size-2 rounded-full #{STATUS_DOTS.fetch(status, "bg-slate-500")}") + text
    end
  end

  # "10:00 a.m."
  def clock(time)
    time.strftime("%-l:%M %P").sub("am", "a.m.").sub("pm", "p.m.")
  end

  def long_date(date)
    date.strftime("%A, %B %-d")
  end

  def window(visit)
    "#{clock(visit.starts_at)} to #{clock(visit.ends_at)}"
  end

  def visit_status(visit)
    return "Completed, return visit needed" if visit.outcome_return_needed?

    visit.overdue? ? "#{visit.status.humanize}, overdue" : visit.status.humanize
  end

  def job_status(job)
    return "Complete" if job.complete?
    return "Closed without finishing" if job.closed?
    return "Open, visit booked" if job.visits.any?(&:active?)

    job.needs_return_visit? ? "Open, return visit needed" : "Open, not booked"
  end
end
