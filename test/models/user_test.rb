require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "stores a bcrypt hash instead of the password" do
    user = User.create!(email_address: "new@example.com", password: "correct horse battery")

    assert user.password_digest.start_with?("$2a$")
    assert_not_includes user.attributes.values.map(&:to_s), "correct horse battery"
    assert_nil User.find(user.id).password
  end

  test "treats differently typed versions of an email as one account" do
    duplicate = User.new(email_address: " SAM@Example.com ", password: "password")

    assert_equal "sam@example.com", duplicate.email_address
    assert_raises(ActiveRecord::RecordNotUnique) { duplicate.save! }
  end
end
