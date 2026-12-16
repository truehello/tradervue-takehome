# Fictional staff, one account each. Safe to run again: existing accounts and passwords are left alone.
# The app has no sign-up page, so this is how accounts are created.
#
# This file is public, so production has no default password and stops if DEMO_PASSWORD is missing.
demo_password = Rails.env.production? ? ENV.fetch("DEMO_PASSWORD") : ENV.fetch("DEMO_PASSWORD", "local-demo-only")

technicians = %w[ sam priya diego mei owen fatima lucas hana ]
office = %w[ nora theo ]
owner = %w[ grace ]

(technicians + office + owner).each do |name|
  User.find_or_create_by!(email_address: "#{name}@example.com") { |user| user.password = demo_password }
end
