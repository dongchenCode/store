class RemoveRequestResponseFromPaymentTransactions < ActiveRecord::Migration[7.1]
  def change
    remove_column :payment_transactions, :request_params, :jsonb
    remove_column :payment_transactions, :response_data, :jsonb
  end
end
