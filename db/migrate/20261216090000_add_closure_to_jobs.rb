class AddClosureToJobs < ActiveRecord::Migration[8.1]
  def change
    add_column :jobs, :closed_at, :datetime
    add_column :jobs, :closed_reason, :text

    add_check_constraint :jobs, "(closed_at IS NULL) = (closed_reason IS NULL)", name: "jobs_closed_with_reason"
    add_check_constraint :jobs, "closed_at IS NULL OR completed_at IS NULL", name: "jobs_closed_or_complete"
  end
end
