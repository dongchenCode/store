class CreateMerchants < ActiveRecord::Migration[7.1]
  def change
    create_table :merchants do |t|
      t.string :name, null: false
      t.string :code, null: false
      t.integer :status, default: 1, null: false
      t.string :contact_name
      t.string :contact_phone
      t.string :contact_email
      t.text :address
      t.text :description
      t.string :logo

      t.timestamps
    end

    add_index :merchants, :code, unique: true
    add_index :merchants, :status
  end
end
