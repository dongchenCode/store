class CreateCartItems < ActiveRecord::Migration[7.1]
  def change
    create_table :cart_items do |t|
      t.string :user_no, null: false, comment: "用户编号"
      t.string :venue_no, comment: "来源会场编号"
      t.string :product_id, null: false, comment: "商品ID"
      t.string :sku_id, null: false, comment: "SKU ID"
      t.integer :quantity, null: false, default: 1, comment: "数量"
      t.string :merchant_code, null: false, comment: "商户代码"

      t.timestamps
    end

    add_index :cart_items, :user_no
    add_index :cart_items, :merchant_code
    add_index :cart_items, [:user_no, :product_id, :sku_id], unique: true, name: "idx_cart_items_unique"
  end
end
