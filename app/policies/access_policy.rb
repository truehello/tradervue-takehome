# Who can open what. This is the one place to read or change role permissions.
#
# Every request from a signed-in person is checked here before its controller action runs.
# Each line is a controller and the actions a role may use. Anything not listed is refused.
#
# The only pages open without signing in are the sign-in form, the test logins and /up.
# Which records a role can reach within those pages is at the bottom of this file.
module AccessPolicy
  ROLES = {
    "office" => {
      "schedules"      => %w[ show ],
      "customers"      => %w[ index show new create edit update ],
      "bookings"       => %w[ new create ],
      "availabilities" => %w[ show ],
      "jobs"           => %w[ show edit update ],
      "closures"       => %w[ new create ],
      "visits"         => %w[ new create edit update ],
      "cancellations"  => %w[ create ]
    },
    "technician" => {
      "my_visits" => %w[ index show update start finish ]
    },
    "owner" => {
      "dashboards"    => %w[ show ],
      "employees"     => %w[ index new create edit update ],
      "job_histories" => %w[ show ]
    }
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

  # A technician reaches only visits assigned to them. Canceled visits are left out, because the work
  # no longer needs the customer's details. Any other visit answers "not found".
  def self.visits_for_technician(user)
    user.technician? ? user.visits.where.not(status: "canceled") : Visit.none
  end
end
