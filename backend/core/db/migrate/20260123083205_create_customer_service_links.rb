class CreateCustomerServiceLinks < ActiveRecord::Migration[7.1]
  def change
    create_table :customer_service_links do |t|
      t.references :merchant, null: false, foreign_key: true
      t.string :name, null: false
      t.string :url, null: false
      t.integer :status, default: 1, null: false
      t.integer :position, default: 0, null: false

      t.timestamps
    end

    add_index :customer_service_links, [:merchant_id, :status]
    add_index :customer_service_links, [:merchant_id, :position]
  end
end
