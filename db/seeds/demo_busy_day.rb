# Fills out the demo day so every technician has several visits and some free time.
# Separate from the other demo files so a site that already has their data, like the hosted one, gets this on its next db:seed.
phones = (184..199).map { "250-555-0#{it}" }

# The demo day is the day Sam is fixing the kitchen tap, whichever day the data was loaded for.
demo_day = Visit.joins(:job).where(jobs: { title: "Leaking kitchen tap" }).minimum(:starts_at)&.to_date

# Runs once, and never adds visits to a day that has passed.
return if demo_day.nil? || demo_day < Date.current || Customer.exists?(phone: phones)

# Sam already has three visits, Priya has 1 to 3 p.m. and Owen has 3 to 5 p.m.
# The early ones are finished or under way, like Sam's. Numbers continue the range reserved for fiction.
[
  [ "Adele", "Winterbourne", "1126 Larkmeadow Street", "Victoria", "Replace kitchen light switch", "Switch is beside the fridge.", "priya", "8:30", "10:00", "Replaced the switch and tested it." ],
  [ "Gordon", "Pelletier", "2387 Stonecrop Road", "Saanich", "Toilet won't stop filling", "Ensuite off the main bedroom.", "priya", "16:00", "17:30" ],
  [ "Nimmi", "Bhatt", "463 Heathermoor Avenue", "Esquimalt", "Water heater making popping sounds", "Tank is in the laundry room.", "diego", "8:00", "10:00", "Flushed the tank. The noise has stopped." ],
  [ "Leonard", "Ostrowski", "1971 Cobblefield Lane", "Oak Bay", "Install laundry tap", "New tap is on the washing machine.", "diego", "11:00", "12:30", :in_progress ],
  [ "Corinne", "Duval", "88 Mistletoe Close", "Langford", "Heat pump blowing cold air", "Outdoor unit is behind the garage.", "diego", "14:30", "16:30" ],
  [ "Terrence", "Okoye", "1542 Fallowfield Drive", "Saanich", "Bedroom outlet loose", "Outlet behind the bed. The customer will move it.", "mei", "9:30", "11:00", :in_progress ],
  [ "Beatrix", "Holloway", "729 Tanglewood Rise", "Colwood", "Install kitchen shelves", "Shelves and brackets are in the dining room.", "mei", "13:00", "15:00" ],
  [ "Arturo", "Benitez", "2064 Skylark Street", "Victoria", "Replace shower head", "Main bathroom. New one is in the box.", "owen", "8:30", "9:30", "Fitted the new shower head. No drips." ],
  [ "Maureen", "Kilbride", "315 Chestnutbank Road", "Sidney", "Furnace filter and tune-up", "Furnace is in the crawl space.", "owen", "11:30", "13:30" ],
  [ "Jaspreet", "Gill", "1688 Cloudberry Way", "Saanich", "Bathroom tap dripping", "Cold side only.", "fatima", "10:30", "12:00" ],
  [ "Rupert", "Ainsworth", "942 Gorsewood Place", "Oak Bay", "Garage light flickering", "Flickers when the door opens.", "fatima", "13:30", "14:30" ],
  [ "Linh", "Pham", "257 Saddlebrook Lane", "Langford", "Dishwasher leaking at the door", "Puddle on the left side after each wash.", "fatima", "16:00", "18:00" ],
  [ "Conrad", "Meissner", "1813 Periwinkle Avenue", "Victoria", "Repair back step", "Second step from the bottom is loose.", "lucas", "12:00", "14:00" ],
  [ "Simone", "Arsenault", "596 Driftmoss Crescent", "Esquimalt", "Replace bathroom fan", "New fan is in the hall closet.", "lucas", "15:30", "17:30" ],
  [ "Malcolm", "Trewin", "2219 Ravensedge Road", "Saanich", "Kitchen drain smells", "Worse in the morning.", "hana", "10:00", "11:30" ],
  [ "Parisa", "Moradi", "134 Willowisp Street", "Victoria", "Mount television bracket", "Living room wall. Bracket is still boxed.", "hana", "14:00", "16:00" ]
].each_with_index do |(first_name, last_name, street, city, title, instructions, technician_name, from, to, progress), n|
  technician = User.find_by!(email_address: "#{technician_name}@example.com")
  starts_at, ends_at = [ from, to ].map { Time.zone.parse("#{demo_day} #{it}") }
  # Someone trying the hosted demo may have booked this time already. Their booking stays.
  next if technician.visits.where.not(status: "canceled").where("starts_at < ? AND ends_at > ?", ends_at, starts_at).exists?

  phoned_in = Time.zone.parse("#{demo_day - (2 + n % 4)} 9:00") + (n % 7).hours
  customer = Customer.create!(first_name: first_name, last_name: last_name, phone: phones[n], street: street, city: city, province: "BC")
  job = customer.jobs.create!(title: title, description: instructions, address: customer.address, created_at: phoned_in,
    completed_at: (ends_at if progress.is_a?(String)))

  details = case progress
  when String then { status: "completed", outcome: "finished", notes: progress, started_at: starts_at, finished_at: ends_at }
  when :in_progress then { status: "in_progress", started_at: starts_at }
  else {}
  end
  job.visits.create!(technician: technician, starts_at: starts_at, ends_at: ends_at, created_at: phoned_in, **details)
end
