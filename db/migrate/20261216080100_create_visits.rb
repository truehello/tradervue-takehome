class CreateVisits < ActiveRecord::Migration[8.1]
  def change
    # Lets one constraint compare both the technician (equals) and the time window (overlaps).
    enable_extension "btree_gist"

    create_table :visits do |t|
      t.references :job, null: false, foreign_key: true
      t.references :technician, null: false, foreign_key: { to_table: :users }
      t.datetime :starts_at, null: false
      t.datetime :ends_at, null: false
      t.string :status, null: false, default: "scheduled"
      t.string :outcome
      t.text :notes, null: false, default: ""
      t.datetime :started_at
      t.datetime :finished_at
      t.datetime :canceled_at
      t.integer :lock_version, null: false, default: 0
      t.timestamps

      t.index :starts_at
      t.check_constraint "ends_at >= starts_at + interval '1 hour'", name: "visits_last_an_hour"
      t.check_constraint "status IN ('scheduled', 'in_progress', 'completed', 'canceled')", name: "visits_status_known"
      t.check_constraint "outcome IS NULL OR outcome IN ('finished', 'return_needed')", name: "visits_outcome_known"
      t.check_constraint "(status = 'completed') = (outcome IS NOT NULL)", name: "visits_outcome_when_completed"

      # A window includes its start but not its end, so one visit can end at noon and the next start at noon.
      t.exclusion_constraint "technician_id WITH =, tsrange(starts_at, ends_at, '[)') WITH &&",
        using: :gist, where: "status <> 'canceled'", name: "visits_no_technician_overlap"
    end
  end
end
