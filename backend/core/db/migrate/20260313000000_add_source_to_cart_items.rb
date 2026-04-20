class AddSourceToCartItems < ActiveRecord::Migration[7.1]
  def change
    add_column :cart_items, :source, :string, default: 'cart', null: false, comment: "来源：cart=购物车, buy_now=立即购买"

    # 更新唯一索引，加入 source（同一商品可同时存在于购物车和立即购买中）
    remove_index :cart_items, name: "idx_cart_items_unique"
    add_index :cart_items, [:user_no, :product_id, :sku_id, :source], unique: true, name: "idx_cart_items_unique"
  end
end
