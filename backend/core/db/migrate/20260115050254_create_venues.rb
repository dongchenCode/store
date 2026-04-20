class CreateVenues < ActiveRecord::Migration[7.1]
  def change
    create_table :venues do |t|
      t.string :name, null: false
      t.string :title, null: false
      t.text :description
      t.jsonb :tags, default: []
      t.string :section, null: false
      t.integer :status, default: 0, null: false
      t.integer :sort_order, default: 0, null: false
      t.string :cover_image

      t.timestamps
    end

    add_index :venues, :section
    add_index :venues, :status
    add_index :venues, :sort_order
  end
end
