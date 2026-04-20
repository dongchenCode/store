class AddExchangeShippingToAfterSaleTickets < ActiveRecord::Migration[7.1]
  def change
    add_column :after_sale_tickets, :exchange_shipping_company, :string
    add_column :after_sale_tickets, :exchange_tracking_number, :string
    add_column :after_sale_tickets, :exchange_shipped_at, :datetime
  end
end
