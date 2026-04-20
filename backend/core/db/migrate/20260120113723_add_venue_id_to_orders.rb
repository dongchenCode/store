class AddVenueIdToOrders < ActiveRecord::Migration[7.1]
  def change
    add_column :orders, :venue_no, :string
  end
end
