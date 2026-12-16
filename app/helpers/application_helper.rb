module ApplicationHelper
  STATUS_STYLES = {
    "scheduled" => "border-sky-300 bg-sky-50 text-sky-950",
    "in_progress" => "border-amber-400 bg-amber-50 text-amber-950",
    "completed" => "border-emerald-300 bg-emerald-50 text-emerald-950",
    "canceled" => "border-slate-300 bg-slate-100 text-slate-700"
  }.freeze

  # The pages in the menu that this person's role can open. The first is where they land after signing in.
  def menu_pages
    [
      [ "Schedule", schedule_path, "schedules", "show" ],
      [ "Customers", customers_path, "customers", "index" ],
      [ "My visits", my_visits_path, "my_visits", "index" ],
      [ "Dashboard", dashboard_path, "dashboards", "show" ]
    ].filter_map { |label, path, controller, action| [ label, path ] if allowed_to?(controller, action) }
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
