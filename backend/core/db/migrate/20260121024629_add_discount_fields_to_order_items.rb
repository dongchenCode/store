class AddDiscountFieldsToOrderItems < ActiveRecord::Migration[7.1]
  def up
    # 订单商品编号（用于分佣关联）- 先允许 null
    add_column :order_items, :order_item_no, :string, comment: '订单商品编号'

    # 会场编号（如果从会场购买）
    add_column :order_items, :venue_no, :string, comment: '会场编号'

    # 价格相关字段
    add_column :order_items, :original_price, :decimal, precision: 10, scale: 2, default: 0, null: false, comment: '商品原价（单价）'
    add_column :order_items, :promotion_discount, :decimal, precision: 10, scale: 2, default: 0, null: false, comment: '促销优惠金额'
    add_column :order_items, :venue_discount, :decimal, precision: 10, scale: 2, default: 0, null: false, comment: '会场折扣金额'
    add_column :order_items, :coupon_discount, :decimal, precision: 10, scale: 2, default: 0, null: false, comment: '优惠券折扣金额'
    add_column :order_items, :final_price, :decimal, precision: 10, scale: 2, default: 0, null: false, comment: '实付金额（扣除所有优惠后）'

    # 为现有记录生成 order_item_no
    execute <<-SQL
      UPDATE order_items
      SET order_item_no = CONCAT(order_no, '-', id)
      WHERE order_item_no IS NULL
    SQL

    # 添加约束
    change_column_null :order_items, :order_item_no, false
    add_index :order_items, :order_item_no, unique: true
  end

  def down
    remove_index :order_items, :order_item_no, if_exists: true
    remove_column :order_items, :order_item_no
    remove_column :order_items, :venue_no
    remove_column :order_items, :original_price
    remove_column :order_items, :promotion_discount
    remove_column :order_items, :venue_discount
    remove_column :order_items, :coupon_discount
    remove_column :order_items, :final_price
  end
end
