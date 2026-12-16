# Fictional customers, jobs and visits, dated around the day this runs.
# bin/rails demo:reset clears them and starts again from today.
today = Date.current

add_job = ->(customer_name, phone, title, address, description, complete: false) do
  Customer.create!(name: customer_name, phone: phone).jobs.create!(title: title, address: "#{address}, Victoria",
    description: description, completed_at: (Time.current if complete))
end

add_visit = ->(job, technician, date, from, to, status = "scheduled", **details) do
  starts_at, ends_at = [ from, to ].map { Time.zone.parse("#{date} #{it}") }
  times = {
    "in_progress" => { started_at: starts_at },
    "completed" => { started_at: starts_at, finished_at: ends_at },
    "canceled" => { canceled_at: starts_at - 1.day }
  }.fetch(status, {})

  job.visits.create!(technician: User.find_by!(email_address: "#{technician}@example.com"), starts_at: starts_at, ends_at: ends_at,
    status: status, **times, **details)
end

# Waiting in the office queue, never visited.
add_job.("Avery Sample", "250-555-0111", "No hot water upstairs", "101 Example Street", "Downstairs taps are fine. Water heater is in the garage.")
add_job.("Blake Demo", "250-555-0112", "Side gate won't latch", "22 Sample Avenue", "Gate is on the left of the house.")

# Sam's day: one finished, one under way and one to come.
light = add_job.("Casey Test", "250-555-0113", "Replace outdoor light", "303 Placeholder Road", "New fixture is on the porch.", complete: true)
add_visit.(light, "sam", today, "8:00", "9:30", "completed", outcome: "finished", notes: "Fitted the new fixture and tested it.")
tap = add_job.("Devon Sample", "250-555-0114", "Leaking kitchen tap", "44 Example Crescent", "Drips constantly. Shutoff valve is under the sink.")
add_visit.(tap, "sam", today, "10:00", "12:00", "in_progress", notes: "Cartridge looks worn.")
furnace = add_job.("Emery Demo", "250-555-0115", "Furnace making a rattling noise", "55 Sample Lane", "Worst when it first turns on.")
add_visit.(furnace, "sam", today, "14:00", "16:00")

# Coworkers' visits today, including a return to a job Diego started.
dishwasher = add_job.("Finley Test", "250-555-0116", "Dishwasher won't drain", "66 Placeholder Drive", "Please call from the gate.")
add_visit.(dishwasher, "diego", today - 2, "9:00", "11:00", "completed", outcome: "return_needed", notes: "Drain pump has failed. Ordered a replacement.")
add_visit.(dishwasher, "priya", today, "13:00", "15:00")
fan = add_job.("Gray Sample", "250-555-0117", "Bathroom fan stopped working", "77 Example Street", "Switch was replaced last year.")
add_visit.(fan, "owen", today, "15:00", "17:00")

# Waiting for a return visit.
toilet = add_job.("Harper Demo", "250-555-0118", "Toilet keeps running", "88 Sample Avenue", "Main floor bathroom.")
add_visit.(toilet, "diego", today - 1, "13:00", "14:30", "completed", outcome: "return_needed", notes: "Needs a fill valve. Not in the van.")

# Closed, because the customer abandoned the repair after a first visit.
fence = add_job.("Kerry Demo", "250-555-0121", "Back fence leaning", "34 Placeholder Road", "Two posts near the shed.")
add_visit.(fence, "owen", today - 3, "10:00", "12:00", "completed", outcome: "return_needed", notes: "Both posts need replacing.")
fence.close("Customer decided to replace the whole fence with another company.") || raise(fence.errors.full_messages.to_sentence)

# Past its scheduled end and never started.
door = add_job.("Indigo Test", "250-555-0119", "Patio door sticks", "99 Placeholder Road", "Track may be bent.")
add_visit.(door, "mei", today - 1, "15:00", "17:00")

# Canceled, then booked again for tomorrow.
outlet = add_job.("Jules Sample", "250-555-0120", "Kitchen outlet has no power", "12 Example Lane", "Breaker has already been checked.")
add_visit.(outlet, "lucas", today, "9:00", "11:00", "canceled")
add_visit.(outlet, "fatima", today + 1, "9:00", "11:00")
