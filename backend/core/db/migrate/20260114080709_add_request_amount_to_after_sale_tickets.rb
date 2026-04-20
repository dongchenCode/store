class AddRequestAmountToAfterSaleTickets < ActiveRecord::Migration[7.1]
  def change
    add_column :after_sale_tickets, :request_amount, :decimal, precision: 10, scale: 2
  end
end
