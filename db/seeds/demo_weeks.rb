# Fills in the two weeks before and after today, around the hand-written situations in demo_jobs.rb.
# Past weekdays are busy and finished. Coming weekdays thin out. Nothing is random, so each run gives the same pattern.
today = ENV["DEMO_DATE"].present? ? Date.iso8601(ENV["DEMO_DATE"]) : Date.current
technicians = %w[ sam priya diego mei owen fatima lucas hana ].map { User.find_by!(email_address: "#{it}@example.com") }
start_times = %w[ 8:00 10:30 13:00 15:30 ]

# Visits for each weekday, starting with the day nearest today.
past_weekdays = [ 8, 9, 7, 8, 10, 8, 9, 7, 8, 9 ]
coming_weekdays = [ 6, 5, 5, 4, 3, 3, 2, 2, 1, 1 ]
holidays = [ [ 12, 25 ], [ 12, 26 ], [ 1, 1 ] ]

# Invented people and street names, like the ones in demo_jobs.rb. All 60 numbers are from the range reserved for fiction.
phones = [ *100..110, *135..183 ].map { "250-555-0#{it}" }
customers = <<~PEOPLE.lines(chomp: true).zip(phones).map do |line, phone|
  Alice Thornbury, 218 Amberfield Road, Victoria
  Benoit Lachance, 1934 Birchhollow Street, Saanich
  Chidi Nwosu, 47 Clovermist Lane, Langford
  Dana Wexler, 1608 Dovetail Avenue, Oak Bay
  Edith Farnham, 825 Emberly Place, Victoria
  Farid Azizi, 2476 Fernshade Drive, Saanich
  Gloria Esposito, 139 Gullwing Crescent, Esquimalt
  Harjit Sandhu, 3012 Hazelmoor Road, Saanich
  Ingrid Halvorsen, 560 Ironbark Close, Colwood
  Joel Abramson, 1745 Jasperwood Street, Victoria
  Keiko Morimoto, 92 Kingletcove Way, Sidney
  Liam Donnelly, 1287 Lanternhill Road, Langford
  Monique Gagnon, 604 Maplehurst Terrace, Victoria
  Nasser Khoury, 2153 Northlea Avenue, Oak Bay
  Olive Prescott, 371 Osprey Nest Lane, Colwood
  Pavel Novotny, 1490 Pinecrest Hollow, Saanich
  Queenie Tam, 718 Quillfeather Street, Victoria
  Rosa Delgado, 2867 Rosemarket Road, Saanich
  Stuart Finlayson, 55 Sandpiper Bend, Sidney
  Tamara Volkova, 1321 Timberline Court, Langford
  Ursula Brandt, 946 Umberstone Road, Victoria
  Victor Mbeki, 2038 Vesper Hill, Oak Bay
  Wendy Ashcombe, 413 Wrenfield Avenue, Esquimalt
  Xavier Dumont, 1576 Yarrowfield Place, Saanich
  Yasmin Siddiqui, 284 Applegarth Street, Victoria
  Zoe Papadakis, 1809 Bluebell Rise, Langford
  Andrew Colquhoun, 633 Candlewick Road, Colwood
  Bianca Ferraro, 2514 Dewberry Lane, Saanich
  Callum Strachan, 78 Elderflower Way, Victoria
  Deepa Krishnan, 1162 Fiddlehead Drive, Langford
  Ernest Wickham, 497 Goosefoot Lane, Sidney
  Frances Boudreau, 1853 Honeysett Avenue, Oak Bay
  Gareth Pryce, 326 Inkberry Street, Victoria
  Helen Stavros, 2791 Junegrass Crescent, Saanich
  Ivan Horvat, 105 Knotwood Place, Esquimalt
  Jasmine Baptiste, 1438 Lilybank Road, Victoria
  Kofi Asante, 862 Mossgate Terrace, Langford
  Laura Hutchings, 2309 Nettlecombe Street, Saanich
  Miguel Santoro, 541 Oatfield Close, Colwood
  Noreen Gilhooly, 1697 Partridge Hill Road, Victoria
  Oscar Lindholm, 34 Quartzbrook Lane, Sidney
  Padma Iyer, 1215 Ridgewillow Avenue, Saanich
  Quentin Marlow, 789 Snowberry Street, Victoria
  Ruth Goldfarb, 2642 Thornapple Drive, Oak Bay
  Simon Yeung, 451 Undercliff Walk, Esquimalt
  Teresa Kaminski, 1983 Violetdene Road, Saanich
  Uma Chandran, 67 Waxwing Court, Langford
  Vincent Leblanc, 1354 Aspenglow Street, Victoria
  Winnie Cheung, 928 Barleycorn Place, Colwood
  Yusuf Demir, 2185 Coppergate Avenue, Saanich
  Anneke Vandenberg, 302 Dunlin Crescent, Sidney
  Bruno Carvalho, 1729 Eventide Road, Victoria
  Cynthia Blackwood, 586 Fogarty Lane, Langford
  Dmitri Sokolov, 2430 Greenfinch Way, Saanich
  Eleanor Fitzroy, 151 Harvestmoon Hill, Oak Bay
  Felix Obermeyer, 1066 Ivorygull Street, Victoria
  Grace-Anne Mulroney, 817 Kelpstone Drive, Colwood
  Hassan El-Amin, 2957 Larchmere Road, Saanich
  Isabel Quintero, 423 Meadowrue Close, Langford
  Jerome Whitlock, 1540 Nighthawk Terrace, Victoria
PEOPLE
  name, street, city = line.split(", ")
  first_name, last_name = name.split(" ", 2)
  Customer.create!(first_name: first_name, last_name: last_name, phone: phone, street: street, city: city, province: "BC")
end

# Title, instructions, hours, and what the technician writes when it's finished.
services = [
  [ "Bathroom sink draining slowly", "Upstairs bathroom.", 1.5, "Cleared the trap and tested the drain." ],
  [ "Water heater inspection", "Tank is in the basement. Use the side door.", 1.5, "Tested the safety valve. Everything looks fine." ],
  [ "Install dishwasher", "New machine is in the kitchen, still boxed.", 2, "Installed it and ran a test cycle. No leaks." ],
  [ "Light switch not working", "Hallway switch by the front door.", 1, "Replaced the switch." ],
  [ "Replace smoke detectors", "Three detectors, one on each floor.", 1.5, "Replaced all three and tested them." ],
  [ "Furnace not heating", "Thermostat is set correctly.", 2, "Replaced the igniter. Heat is back on." ],
  [ "Interior door won't close", "Back bedroom.", 1, "Planed the edge and adjusted the hinges." ],
  [ "Kitchen faucet replacement", "New faucet is under the sink.", 1.5, "Fitted the new faucet and checked for drips." ],
  [ "Gutter cleaning", "Single-storey house. Hose is at the back.", 2, "Cleared all the gutters and both downspouts." ],
  [ "Outdoor outlet has no power", "Near the back deck.", 1.5, "Replaced a worn outlet and added a weather cover." ],
  [ "Toilet leaking at the base", "Main floor bathroom.", 1.5, "Replaced the seal and reset the toilet." ],
  [ "Patch drywall", "Doorknob hole in the spare room.", 2, "Patched and sanded. Ready to paint." ],
  [ "Heat pump service", "Outdoor unit is on the north side.", 2, "Cleaned the coils and changed the filter." ],
  [ "Garbage disposal jammed", "Hums but doesn't turn.", 1, "Removed a bottle cap. Working again." ],
  [ "Install ceiling light", "Dining room. Fixture is on the table.", 1.5, "Installed the light and tested the dimmer." ],
  [ "Window won't lock", "Living room, left side.", 1, "Replaced the lock and adjusted the frame." ],
  [ "Washing machine hose replacement", "Laundry is off the garage.", 1, "Replaced both hoses." ],
  [ "Loose stair handrail", "Basement stairs.", 1, "Fixed the brackets into the studs." ],
  [ "Weatherstrip front door", "Drafty along the bottom.", 1, "Fitted new weatherstripping and a door sweep." ],
  [ "Low water pressure in shower", "Other taps are fine.", 1, "Cleaned out the shower head and cartridge." ],
  [ "Thermostat installation", "Customer has the new thermostat.", 1, "Installed it and set up the schedule." ],
  [ "Deck board replacement", "Two soft boards near the steps.", 2, "Replaced three boards. One more had started to rot." ],
  [ "Range hood fan noisy", "Rattles on the high setting.", 1, "Tightened the housing and cleaned the fan." ],
  [ "Shut off outdoor taps for winter", "One tap at the front and one at the back.", 1, "Drained both lines and closed the valves." ],
  [ "Bathtub caulking", "Main bathroom.", 1.5, "Removed the old caulking and sealed it again. Keep dry for a day." ],
  [ "Breaker keeps tripping", "Happens when the kettle and toaster are both on.", 1.5, "Moved one outlet to its own circuit." ],
  [ "Fence gate repair", "Gate is on the right side of the house.", 1.5, "Rehung the gate and replaced the latch." ],
  [ "Sump pump check", "Basement, behind the stairs.", 1, "Cleaned the pit and tested the pump." ],
  [ "Install bathroom grab bars", "Beside the tub and the toilet.", 1.5, "Installed two bars into solid blocking." ]
]

# Repairs that take two visits: what the first visit finds, and how the second one finishes.
two_visit_services = [
  [ "Oven not heating", "Stovetop still works.", 1.5, "Replaced the element. Oven holds its temperature.", "Bake element has failed. Ordered a replacement." ],
  [ "Dryer not spinning", "Laundry is in the basement.", 1.5, "Fitted the new belt and tested a full load.", "Belt has snapped. Need the right size for this model." ],
  [ "Leak under bathroom floor", "Damp patch on the ceiling below.", 2, "Replaced the cracked pipe. Everything is dry.", "Found a cracked pipe. Need more time and a longer section." ],
  [ "Baseboard heater cold", "Second bedroom.", 1, "Replaced the thermostat. Heating normally.", "Wall thermostat has failed. Need a matching part." ]
]

# Every technician and start time, ordered so a day's visits spread across both.
slots = ->(day_number) do
  32.times.map { |n| [ technicians[(day_number + 3 * n) % 8], start_times[(day_number + n + n / 8) % 4] ] }
end

add_visit = ->(job, technician, starts_at, hours, notes: "", outcome: nil) do
  ends_at = starts_at + hours.hours
  details = outcome ? { status: "completed", outcome: outcome, notes: notes, started_at: starts_at, finished_at: ends_at } : {}
  job.visits.create!(technician: technician, starts_at: starts_at, ends_at: ends_at, created_at: job.created_at, **details)
end

weekdays = ->(dates) { dates.select { it.on_weekday? && holidays.exclude?([ it.month, it.day ]) } }
visits_on = {}
weekdays.((today - 14..today - 1).to_a.reverse).each_with_index { |date, n| visits_on[date] = past_weekdays[n] }
weekdays.((today + 1..today + 14).to_a).each_with_index { |date, n| visits_on[date] = coming_weekdays[n] }
# Saturdays are quiet, and only the past ones have work. Sundays are closed.
(today - 14..today - 1).select(&:saturday?).each { visits_on[it] = 3 }

added = 0
waiting_for_return = []

visits_on.sort.each_with_index do |(date, count), day_number|
  free = slots.(day_number).filter_map do |technician, time|
    # The demo books Sam for tomorrow, so that day stays open.
    next if technician.name == "Sam" && date == today + 1

    starts_at = Time.zone.parse("#{date} #{time}")
    taken = technician.visits.where.not(status: "canceled").where("starts_at < ? AND ends_at > ?", starts_at + 2.hours, starts_at)
    [ technician, starts_at ] if taken.none?
  end

  free.first(count).each do |technician, starts_at|
    past = date < today

    if waiting_for_return.any? && waiting_for_return.first[:from] <= date
      waiting_for_return.shift => { job:, hours:, notes: }
      add_visit.(job, technician, starts_at, hours, **(past ? { outcome: "finished", notes: notes } : {}))
      job.update!(completed_at: starts_at + hours.hours) if past
      next
    end

    needs_return = past && added % 11 == 5
    title, instructions, hours, finished, part_needed = needs_return ? two_visit_services[added / 11 % 4] : services[added % services.size]
    customer = customers[added % customers.size]
    # Jobs are phoned in a few days before the visit, and before today.
    phoned_in = [ starts_at.to_date, today ].min - (1 + added % 5)
    job = customer.jobs.create!(title: title, description: instructions, address: customer.address,
      created_at: Time.zone.parse("#{phoned_in} 9:00") + (added % 7).hours)

    if past && added % 17 == 9
      # The customer asked for another day.
      planned = starts_at - (date.monday? ? 3 : 1).days
      job.update!(created_at: planned - 3.days)
      job.visits.create!(technician: technician, starts_at: planned, ends_at: planned + hours.hours, status: "canceled",
        canceled_at: planned - 1.day, created_at: job.created_at)
    end

    if needs_return
      add_visit.(job, technician, starts_at, hours, outcome: "return_needed", notes: part_needed)
      waiting_for_return << { job: job, hours: hours, notes: finished, from: date + 3 }
    elsif past
      add_visit.(job, technician, starts_at, hours, outcome: "finished", notes: finished)
      job.update!(completed_at: starts_at + hours.hours)
    else
      add_visit.(job, technician, starts_at, hours)
    end
    added += 1
  end
end
