CI.run do
  step "Setup", "bin/setup --skip-server"
  step "Rails eager loading", "bin/rails zeitwerk:check"
  step "Rails tests", "bin/rails test"
  step "Browser tests", "bin/rails test:system"
  step "Ruby lint", "bundle exec rubocop"
  step "Rails security scan", "bundle exec brakeman --no-pager"
  step "Gem vulnerability audit", "bundle exec bundler-audit check --update"
end
