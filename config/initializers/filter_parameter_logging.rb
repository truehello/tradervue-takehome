# Be sure to restart your server when you modify this file.

# Configure parameters to be partially matched (e.g. passw matches password) and filtered from the log file.
# Use this to limit dissemination of sensitive information.
# See the ActiveSupport::ParameterFilter documentation for supported notations and behaviors.
Rails.application.config.filter_parameters += [
  :passw, :email, :secret, :token, :_key, :crypt, :salt, :certificate, :otp, :ssn, :cvv, :cvc,
  # Customer details and free-text notes.
  :first_name, :last_name, :phone, :street, :city, :address, :title, :description, :notes, :reason, :query,
  # Employee details from Settings.
  "employee.name", :weekly_hours
]
