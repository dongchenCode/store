class CreateVenueProducts < ActiveRecord::Migration[7.1]
  def change
    create_table :venue_products do |t|
      t.references :venue, null: false, foreign_key: true
      t.string :product_id, null: false
      t.integer :sort_order, default: 0, null: false

      t.timestamps
    end

    add_index :venue_products, :product_id
    add_index :venue_products, [:venue_id, :product_id], unique: true
  end
end
