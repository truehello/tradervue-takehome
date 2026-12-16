require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "stores a bcrypt hash instead of the password" do
    user = User.create!(name: "New", email_address: "new@example.com", role: "technician", password: "correct horse battery")

    assert user.password_digest.start_with?("$2a$")
    assert_not_includes user.attributes.values.map(&:to_s), "correct horse battery"
    assert_nil User.find(user.id).password
  end

  test "treats differently typed versions of an email as one account" do
    duplicate = User.new(name: "New", email_address: " SAM@Example.com ", role: "technician", password: "password")

    assert_equal "sam@example.com", duplicate.email_address
    assert_raises(ActiveRecord::RecordNotUnique) { duplicate.save! }
  end

  test "needs one of the three roles" do
    [ nil, "", "admin" ].each do |role|
      assert_not User.new(name: "New", email_address: "new@example.com", password: "password", role: role).valid?
    end
  end

  test "the database refuses an unknown role even when validation is skipped" do
    assert_raises(ActiveRecord::StatementInvalid) { users(:sam).update_column(:role, "admin") }
  end
end
