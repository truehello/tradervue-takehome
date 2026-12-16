class AddNameToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :name, :string
    up_only { execute "UPDATE users SET name = initcap(split_part(email_address, '@', 1))" }
    change_column_null :users, :name, false
  end
end
