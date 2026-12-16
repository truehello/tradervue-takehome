namespace :demo do
  desc "Delete all customers, jobs and visits, then add fresh demo data dated from today (development only)"
  task reset: :environment do
    abort "demo:reset only runs in development or test." unless Rails.env.local?

    ActiveRecord::Base.transaction do
      [ Visit, Job, Customer ].each(&:delete_all)
      Rails.application.load_seed
    end
    puts "Added #{Job.count} jobs and #{Visit.count} visits, dated around #{Date.current}."
  end
end
