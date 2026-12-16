# Fictional staff, one account each. Safe to run again: it resets roles but leaves existing passwords alone.
# The owner can add employees in Settings. Seeds provide the fictional demo accounts.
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
    if user.new_record?
      user.password = demo_password
      user.weekly_hours = WeeklySchedule::NEW_EMPLOYEE_WEEK if name == "theo"
    end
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

# Outside the check above, so it also reaches a site that already has the rest. It adds its visits once.
Customer.transaction(requires_new: true) { load Rails.root.join("db/seeds/demo_busy_day.rb") }
