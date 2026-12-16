class CreateCustomersAndJobs < ActiveRecord::Migration[8.1]
  def change
    create_table :customers do |t|
      t.string :name, null: false
      t.string :phone, null: false
      t.timestamps
    end

    create_table :jobs do |t|
      t.references :customer, null: false, foreign_key: true
      t.string :title, null: false
      t.string :address, null: false
      t.text :description, null: false, default: ""
      t.datetime :completed_at
      # Rails raises an error when a form was loaded before someone else's change.
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
  end
end
