# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_16_205400) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "btree_gist"
  enable_extension "pg_catalog.plpgsql"

  create_table "customers", force: :cascade do |t|
    t.string "phone", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "street", null: false
    t.string "city", null: false
    t.string "province", null: false
  end

  create_table "jobs", force: :cascade do |t|
    t.bigint "customer_id", null: false
    t.string "title", null: false
    t.string "address", null: false
    t.text "description", default: "", null: false
    t.datetime "completed_at"
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "closed_at"
    t.text "closed_reason"
    t.index ["customer_id"], name: "index_jobs_on_customer_id"
    t.check_constraint "(closed_at IS NULL) = (closed_reason IS NULL)", name: "jobs_closed_with_reason"
    t.check_constraint "closed_at IS NULL OR completed_at IS NULL", name: "jobs_closed_or_complete"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "role", null: false
    t.string "name", null: false
    t.jsonb "weekly_hours"
    t.boolean "active", default: true, null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
    t.check_constraint "role::text = ANY (ARRAY['office'::character varying, 'technician'::character varying, 'owner'::character varying]::text[])", name: "users_role_known"
  end

  create_table "visits", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "technician_id", null: false
    t.datetime "starts_at", null: false
    t.datetime "ends_at", null: false
    t.string "status", default: "scheduled", null: false
    t.string "outcome"
    t.text "notes", default: "", null: false
    t.datetime "started_at"
    t.datetime "finished_at"
    t.datetime "canceled_at"
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["job_id"], name: "index_visits_on_job_id"
    t.index ["starts_at"], name: "index_visits_on_starts_at"
    t.index ["technician_id"], name: "index_visits_on_technician_id"
    t.check_constraint "(status::text = 'completed'::text) = (outcome IS NOT NULL)", name: "visits_outcome_when_completed"
    t.check_constraint "ends_at >= (starts_at + 'PT1H'::interval)", name: "visits_last_an_hour"
    t.check_constraint "outcome IS NULL OR (outcome::text = ANY (ARRAY['finished'::character varying, 'return_needed'::character varying]::text[]))", name: "visits_outcome_known"
    t.check_constraint "status::text = ANY (ARRAY['scheduled'::character varying, 'in_progress'::character varying, 'completed'::character varying, 'canceled'::character varying]::text[])", name: "visits_status_known"
    t.exclusion_constraint "technician_id WITH =, tsrange(starts_at, ends_at, '[)'::text) WITH &&", where: "(status)::text <> 'canceled'::text", using: :gist, name: "visits_no_technician_overlap"
  end

  add_foreign_key "jobs", "customers"
  add_foreign_key "sessions", "users"
  add_foreign_key "visits", "jobs"
  add_foreign_key "visits", "users", column: "technician_id"
end
