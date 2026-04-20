class CreateOrderItems < ActiveRecord::Migration[7.1]
  def change
    create_table :order_items do |t|
      t.references :order, null: false, foreign_key: true
      t.string :product_id, null: false
      t.jsonb :product_snapshot, default: {}, null: false
      t.integer :quantity, default: 1, null: false
      t.decimal :unit_price, precision: 10, scale: 2, default: 0, null: false
      t.decimal :total_price, precision: 10, scale: 2, default: 0, null: false

      t.timestamps
    end

    add_index :order_items, :product_id
  end
end
