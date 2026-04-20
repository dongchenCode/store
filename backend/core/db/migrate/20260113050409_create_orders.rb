class CreateOrders < ActiveRecord::Migration[7.1]
  def change
    create_table :orders do |t|
      t.string :order_no, null: false
      t.references :user, null: false, foreign_key: true
      t.references :merchant, null: false, foreign_key: true
      t.integer :status, default: 0, null: false
      t.integer :shipping_type, default: 0, null: false
      t.decimal :total_amount, precision: 10, scale: 2, default: 0, null: false
      t.decimal :product_amount, precision: 10, scale: 2, default: 0, null: false
      t.decimal :shipping_fee, precision: 10, scale: 2, default: 0, null: false
      t.jsonb :shipping_address, default: {}
      t.references :admin_user, foreign_key: true
      t.string :shipping_no
      t.string :shipping_company
      t.datetime :shipped_at
      t.datetime :completed_at
      t.text :remark

      t.timestamps
    end

    add_index :orders, :order_no, unique: true
    add_index :orders, :status
    add_index :orders, [:merchant_id, :status]
    add_index :orders, [:user_id, :status]
  end
end
