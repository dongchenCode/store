class RemoveShippingFieldsFromOrders < ActiveRecord::Migration[7.1]
  def change
    remove_column :orders, :shipping_company, :string
    remove_column :orders, :shipping_no, :string
    remove_column :orders, :shipping_data, :jsonb
    remove_column :orders, :shipping_status, :string
    remove_column :orders, :shipping_subscribed, :boolean
  end
end
