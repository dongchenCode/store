class CreateMerchantUserMerchants < ActiveRecord::Migration[7.1]
  def change
    create_table :merchant_user_merchants do |t|
      t.references :merchant_user, null: false, foreign_key: true
      t.references :merchant, null: false, foreign_key: true
      t.boolean :is_primary, default: false, null: false

      t.timestamps
    end

    add_index :merchant_user_merchants, [:merchant_user_id, :merchant_id], unique: true, name: 'idx_merchant_user_merchants_unique'
  end
end
