# One-click sign-in for testing, with one fictional account per role and no password.
# Production leaves this off unless DEMO_LOGINS is "true", because anyone could then sign in as any of the three.
module DemoLogin
  ACCOUNTS = {
    "office" => "nora@example.com",
    "technician" => "sam@example.com",
    "owner" => "grace@example.com"
  }.freeze

  def self.enabled?
    Rails.configuration.x.demo_logins
  end

  def self.find_user(role)
    User.find_by(email_address: ACCOUNTS[role], role: role) if ACCOUNTS.key?(role)
  end
end
