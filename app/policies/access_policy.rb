# Who can open what. This is the one place to read or change role permissions.
#
# Every request from a signed-in person is checked here before its controller action runs.
# Each line is a controller and the actions a role may use. Anything not listed is refused.
#
# The only pages open without signing in are the sign-in form, the test logins and /up.
# Rules about individual records, such as a technician's own visits, will join this file with those records.
module AccessPolicy
  ROLES = {
    "office"     => {
      "schedules" => %w[ show ],
      "customers" => %w[ index show new create edit update ],
      "jobs"      => %w[ show new create edit update ],
      "visits"    => %w[ new create edit update ],
      "cancellations" => %w[ create ]
    },
    "technician" => { "my_visits"  => %w[ index ] },
    "owner"      => { "dashboards" => %w[ show ] }
  }.freeze

  EVERY_ROLE = {
    "home"     => %w[ show ],
    "sessions" => %w[ destroy ]
  }.freeze

  # Only the role saved in the database counts. Nothing sent by the browser is used.
  def self.allows?(user, controller, action)
    return false unless user

    [ EVERY_ROLE, ROLES.fetch(user.role, {}) ].any? { |rules| rules.fetch(controller, []).include?(action) }
  end
end
