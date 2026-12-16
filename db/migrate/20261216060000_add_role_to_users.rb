class AddRoleToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :role, :string

    # Accounts made before roles existed get the one with the least access. Seeding then corrects the demo staff.
    up_only { execute "UPDATE users SET role = 'technician'" }

    change_column_null :users, :role, false
    add_check_constraint :users, "role IN ('office', 'technician', 'owner')", name: "users_role_known"
  end
end
