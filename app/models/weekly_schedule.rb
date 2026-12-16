# A repeating schedule in Victoria local time, with one work window per day.
class WeeklySchedule
  DAYS = Date::DAYNAMES.rotate.map(&:downcase).freeze
  TIMES = (Visit::OPENS_AT...Visit::CLOSES_AT).flat_map { [ format("%02d:00", it), format("%02d:30", it) ] }
    .append(format("%02d:00", Visit::CLOSES_AT)).freeze
  COMPANY_HOURS = { "start" => TIMES.first, "end" => TIMES.last }.freeze
  STANDARD_WEEK = DAYS.index_with { COMPANY_HOURS }.freeze
  NEW_EMPLOYEE_WEEK = STANDARD_WEEK.slice(*DAYS.first(5)).freeze

  def initialize(hours)
    # Staff created before settings worked the full booking day. An explicit empty week means days off.
    @hours = hours || STANDARD_WEEK
  end

  def on(day)
    @hours.fetch(day, {}).values_at("start", "end").map(&:presence)
  end

  def errors
    DAYS.filter_map do |day|
      starts, ends = on(day)
      next unless starts || ends

      if !TIMES.include?(starts) || !TIMES.include?(ends)
        "Choose both a start and an end for #{day.humanize}, or leave both Off."
      elsif ends <= starts
        "#{day.humanize}'s end time must be after its start time."
      end
    end
  end

  def self.day_for(date)
    DAYS.fetch(date.cwday - 1)
  end

  def self.time_label(time)
    Time.zone.parse(time).strftime("%-l:%M %P").sub("am", "a.m.").sub("pm", "p.m.")
  end
end
