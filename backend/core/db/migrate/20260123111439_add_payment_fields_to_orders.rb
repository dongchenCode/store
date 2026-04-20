class AddPaymentFieldsToOrders < ActiveRecord::Migration[7.1]
  def change
    add_column :orders, :paid_at, :datetime
    add_column :orders, :payment_method, :string
  end
end
