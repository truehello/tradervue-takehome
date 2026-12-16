# Fictional customers, jobs and visits, dated around the day this runs.
# bin/rails demo:reset clears them and starts again from today.
# DEMO_DATE=2026-12-17 dates everything around that day instead, so it can be loaded before the demo.
today = ENV["DEMO_DATE"].present? ? Date.iso8601(ENV["DEMO_DATE"]) : Date.current

# Invented people and street names in real towns around Victoria. Numbers from 555-0100 to 555-0199 are reserved for fiction.
add_job = ->(first_name, last_name, phone, street, city, title, description, address: nil) do
  customer = Customer.create!(first_name: first_name, last_name: last_name, phone: phone, street: street, city: city, province: "BC")
  # Phoned in before any of the visits below, whatever time of day this runs.
  customer.jobs.create!(title: title, address: address || customer.address, description: description, created_at: Time.zone.parse("#{today - 5} 9:00"))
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
add_job.("Margaret", "Ellison", "250-555-0111", "1420 Alderbrook Street", "Victoria", "No hot water upstairs", "Downstairs taps are fine. Water heater is in the garage.")
add_job.("Daniel", "Okafor", "250-555-0112", "86 Kestrel Lane", "Oak Bay", "Side gate won't latch", "Gate is on the left of the house.")

# Sam's day: one finished, one under way and one to come.
light = add_job.("Joanne", "Whitford", "250-555-0113", "2715 Marigold Crescent", "Saanich", "Replace outdoor light", "New fixture is on the porch.")
light_visit = add_visit.(light, "sam", today, "8:00", "9:30", "completed", outcome: "finished", notes: "Fitted the new fixture and tested it.")
light.update!(completed_at: light_visit.finished_at)
tap = add_job.("Raj", "Dhaliwal", "250-555-0114", "938 Tidewater Avenue", "Esquimalt", "Leaking kitchen tap", "Drips constantly. Shutoff valve is under the sink.")
add_visit.(tap, "sam", today, "10:00", "12:00", "in_progress", notes: "Cartridge looks worn.")
furnace = add_job.("Claire", "Beaumont", "250-555-0115", "511 Juniper Hill Road", "Victoria", "Furnace making a rattling noise", "Worst when it first turns on.")
add_visit.(furnace, "sam", today, "14:00", "16:00")

# Coworkers' visits today, including a return to a job Diego started.
dishwasher = add_job.("Marcus", "Lindqvist", "250-555-0116", "3304 Heronwood Place", "Saanich", "Dishwasher won't drain", "Please call from the gate.")
add_visit.(dishwasher, "diego", today - 2, "9:00", "11:00", "completed", outcome: "return_needed", notes: "Drain pump has failed. Ordered a replacement.")
add_visit.(dishwasher, "priya", today, "13:00", "15:00")
fan = add_job.("Susan", "Chow", "250-555-0117", "1177 Foxglove Street", "Victoria", "Bathroom fan stopped working", "Switch was replaced last year.")
add_visit.(fan, "owen", today, "15:00", "17:00")

# Waiting for a return visit.
toilet = add_job.("Peter", "MacAulay", "250-555-0118", "642 Saltspray Road", "Colwood", "Toilet keeps running", "Main floor bathroom.")
add_visit.(toilet, "diego", today - 1, "13:00", "14:30", "completed", outcome: "return_needed", notes: "Needs a fill valve. Not in the van.")

# Closed, because the customer abandoned the repair after a first visit.
fence = add_job.("Aisha", "Rahman", "250-555-0121", "2240 Driftwood Close", "Sidney", "Back fence leaning", "Two posts near the shed.")
add_visit.(fence, "owen", today - 3, "10:00", "12:00", "completed", outcome: "return_needed", notes: "Both posts need replacing.")
fence.close("Customer decided to replace the whole fence with another company.") || raise(fence.errors.full_messages.to_sentence)

# Past its scheduled end and never started.
door = add_job.("Elena", "Petrova", "250-555-0119", "29 Larkspur Terrace", "Langford", "Patio door sticks", "Track may be bent.")
add_visit.(door, "mei", today - 1, "15:00", "17:00")

# Canceled, then booked again for tomorrow.
outlet = add_job.("Tom", "Harrington", "250-555-0120", "1856 Cedarwind Avenue", "Saanich", "Kitchen outlet has no power", "Breaker has already been checked.")
add_visit.(outlet, "lucas", today, "9:00", "11:00", "canceled")
add_visit.(outlet, "fatima", today + 1, "9:00", "11:00")

# Earlier customers with finished repairs, so the customer list and job histories have something to look through.
[
  [ "Grant", "Sorensen", "250-555-0122", "774 Willowmere Road", "Saanich", "Replace bathroom faucet", "priya", 6, "Fitted the new faucet. No leaks." ],
  [ "Mei-Ling", "Tsang", "250-555-0123", "1309 Copperleaf Street", "Victoria", "Dryer vent cleaning", "owen", 8, "Cleared a large lint blockage." ],
  [ "Robert", "Kowalski", "250-555-0124", "58 Pebblebrook Way", "Langford", "Garage door won't close", "hana", 9, "Realigned the safety sensors." ],
  [ "Nadia", "Haddad", "250-555-0125", "2081 Seabright Avenue", "Oak Bay", "Furnace inspection", "lucas", 12, "Changed the filter. Everything else is fine." ],
  [ "William", "Tremblay", "250-555-0126", "417 Thistledown Drive", "Colwood", "Broken window latch", "diego", 14, "Replaced the latch." ],
  [ "Priscilla", "Adeyemi", "250-555-0127", "1663 Moonstone Place", "Saanich", "Kitchen sink backing up", "sam", 15, "Cleared the trap and tested the drain." ],
  [ "Hugh", "Pemberton", "250-555-0128", "905 Old Orchard Lane", "Sidney", "Porch railing loose", "mei", 19, "Reset two posts and tightened the railing." ],
  [ "Sofia", "Marchetti", "250-555-0129", "330 Bramblewood Court", "Victoria", "Ceiling fan installation", "fatima", 21, "Installed and balanced the fan." ],
  [ "Jason", "Littlejohn", "250-555-0130", "1248 Ravenswood Road", "Esquimalt", "Hot water tank flush", "priya", 26, "Flushed the tank. It should last a few more years." ],
  [ "Karen", "Nakamura", "250-555-0131", "2590 Primrose Hill", "Oak Bay", "Outdoor tap dripping", "sam", 28, "Replaced the washer." ],
  [ "Omar", "Farouk", "250-555-0132", "71 Silverfern Crescent", "Langford", "Thermostat replacement", "owen", 33, "Installed the new thermostat and showed how to set it." ],
  [ "Brenda", "Gallagher", "250-555-0133", "1512 Windrush Street", "Victoria", "Gutter repair", "hana", 40, "Resealed two joints at the back." ]
].each do |first_name, last_name, phone, street, city, title, technician, days_ago, notes|
  job = add_job.(first_name, last_name, phone, street, city, title, "")
  visit = add_visit.(job, technician, today - days_ago, "10:00", "12:00", "completed", outcome: "finished", notes: notes)
  job.update!(created_at: visit.starts_at - 3.days, completed_at: visit.finished_at)
end

# A landlord whose service address isn't their own.
shower = add_job.("Vivian", "Castellanos", "250-555-0134", "2033 Hollybank Road", "Oak Bay", "Shower won't stay hot",
  "Rental suite. The tenant is home after 3 p.m.", address: "15 Quail Ridge Way, Langford, BC")
add_visit.(shower, "hana", today + 1, "15:00", "17:00")
