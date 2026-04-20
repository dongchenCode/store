class AddTrustedToMerchantUsers < ActiveRecord::Migration[7.1]
  def change
    add_column :merchant_users, :trusted, :boolean, default: false, null: false
  end
end
