# frozen_string_literal: true

class CreateMerchantCustomers < ActiveRecord::Migration[7.1]
  def change
    create_table :merchant_customers do |t|
      t.references :merchant, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.integer :orders_count, default: 0, null: false
      t.decimal :total_amount, precision: 12, scale: 2, default: 0, null: false
      t.datetime :last_order_at
      t.timestamps
    end

    add_index :merchant_customers, [:merchant_id, :user_id], unique: true
  end
end
