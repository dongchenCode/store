class FixOrderItemsOriginalPriceComment < ActiveRecord::Migration[7.1]
  def change
    # 修正字段注释：original_price 存的是商品总原价，不是单价
    change_column_comment :order_items, :original_price, '商品总原价（= SKU单价 × 数量，不含促销优惠）'
  end
end
