class AddReturnFieldsToAfterSaleTickets < ActiveRecord::Migration[7.1]
  def change
    add_column :after_sale_tickets, :return_tracking_number, :string
    add_column :after_sale_tickets, :return_shipping_company, :string
    add_column :after_sale_tickets, :returned_at, :datetime
  end
end
