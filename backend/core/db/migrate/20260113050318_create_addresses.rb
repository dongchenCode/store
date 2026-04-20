class CreateAddresses < ActiveRecord::Migration[7.1]
  def change
    create_table :addresses do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.string :phone, null: false
      t.string :province, null: false
      t.string :city, null: false
      t.string :district, null: false
      t.string :address, null: false
      t.string :postal_code
      t.boolean :is_default, default: false, null: false

      t.timestamps
    end

    add_index :addresses, [:user_id, :is_default]
  end
end
