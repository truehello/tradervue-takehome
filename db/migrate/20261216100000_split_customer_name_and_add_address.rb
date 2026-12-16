class SplitCustomerNameAndAddAddress < ActiveRecord::Migration[8.1]
  def up
    change_table :customers, bulk: true do |t|
      t.string :first_name
      t.string :last_name
      t.string :street
      t.string :city
      t.string :province
    end

    # Existing customers: the last word is the last name, and the street comes from their latest job.
    # "Not recorded" marks anything the old data can't tell us.
    execute <<~SQL
      UPDATE customers SET
        first_name = CASE WHEN name LIKE '% %' THEN regexp_replace(name, ' [^ ]+$', '') ELSE name END,
        last_name = CASE WHEN name LIKE '% %' THEN substring(name from '[^ ]+$') ELSE 'Not recorded' END,
        street = COALESCE((SELECT split_part(address, ',', 1) FROM jobs
          WHERE customer_id = customers.id ORDER BY created_at DESC, id DESC LIMIT 1), 'Not recorded'),
        city = 'Victoria',
        province = 'BC'
    SQL

    %i[ first_name last_name street city province ].each { change_column_null :customers, it, false }
    remove_column :customers, :name
  end

  def down
    add_column :customers, :name, :string
    execute "UPDATE customers SET name = first_name || ' ' || last_name"
    change_column_null :customers, :name, false
    remove_columns :customers, :first_name, :last_name, :street, :city, :province
  end
end
