CI.run do
  step "Setup", "bin/setup --skip-server"
  step "Rails tests", "bin/rails test"
  step "Browser tests", "bin/rails test:system"
end
