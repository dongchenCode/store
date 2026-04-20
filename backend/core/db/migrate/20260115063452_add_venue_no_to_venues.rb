class AddVenueNoToVenues < ActiveRecord::Migration[7.1]
  def change
    add_column :venues, :venue_no, :string
    add_index :venues, :venue_no, unique: true
  end
end
