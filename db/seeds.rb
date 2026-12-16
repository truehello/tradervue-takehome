# Fictional staff, one account each. Safe to run again: it resets roles but leaves existing passwords alone.
# The app has no sign-up page, so this is how accounts are created.
#
# This file is public, so production has no default password and stops if DEMO_PASSWORD is missing.
demo_password = Rails.env.production? ? ENV.fetch("DEMO_PASSWORD") : ENV.fetch("DEMO_PASSWORD", "local-demo-only")

staff = {
  "technician" => %w[ sam priya diego mei owen fatima lucas hana ],
  "office" => %w[ nora theo ],
  "owner" => %w[ grace ]
}

staff.each do |role, names|
  names.each do |name|
    user = User.find_or_initialize_by(email_address: "#{name}@example.com")
    user.password = demo_password if user.new_record?
    user.update!(name: name.capitalize, role: role)
  end
end

# All or nothing. Half-loaded jobs would otherwise stay that way, because the next run would find customers and stop.
if Customer.none?
  Customer.transaction(requires_new: true) do
    load Rails.root.join("db/seeds/demo_jobs.rb")
    load Rails.root.join("db/seeds/demo_weeks.rb")
  end
end
