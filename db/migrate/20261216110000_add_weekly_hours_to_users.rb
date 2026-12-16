class AddWeeklyHoursToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :weekly_hours, :jsonb
  end
end
