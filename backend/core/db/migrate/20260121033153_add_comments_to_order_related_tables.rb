class AddCommentsToOrderRelatedTables < ActiveRecord::Migration[7.1]
  def up
    # ========== orders 表字段注释 ==========
    change_column_comment :orders, :order_no, '订单编号（唯一业务标识）'
    change_column_comment :orders, :merchant_id, '商户ID'
    change_column_comment :orders, :user_no, '用户编号'
    change_column_comment :orders, :status, '订单状态（0-待支付, 1-已支付, 2-已发货, 3-已完成, 4-已取消, 5-已退款）'
    change_column_comment :orders, :shipping_type, '配送方式'
    change_column_comment :orders, :total_amount, '订单总金额（实付）'
    change_column_comment :orders, :product_amount, '商品总金额（优惠后）'
    change_column_comment :orders, :shipping_fee, '运费'
    change_column_comment :orders, :shipping_address, '收货地址快照'
    change_column_comment :orders, :admin_user_id, '后台操作员ID'
    change_column_comment :orders, :shipping_no, '物流单号'
    change_column_comment :orders, :shipping_company, '物流公司'
    change_column_comment :orders, :shipped_at, '发货时间'
    change_column_comment :orders, :completed_at, '完成时间'
    change_column_comment :orders, :received_at, '签收时间'
    change_column_comment :orders, :cancelled_at, '取消时间'
    change_column_comment :orders, :remark, '订单备注'
    change_column_comment :orders, :user_coupon_id, '用户优惠券ID'
    change_column_comment :orders, :discount_amount, '优惠券抵扣金额'
    change_column_comment :orders, :coupon_snapshot, '优惠券快照'
    change_column_comment :orders, :venue_discount_amount, '会场折扣总金额'
    change_column_comment :orders, :distributor_path, '分销路径快照（下单时用户的分销关系链）'

    # ========== order_items 表字段注释 ==========
    change_column_comment :order_items, :order_no, '订单编号'
    change_column_comment :order_items, :product_id, '商品ID（MongoDB ObjectId）'
    change_column_comment :order_items, :product_snapshot, '商品快照（含SKU信息）'
    change_column_comment :order_items, :quantity, '购买数量'
    change_column_comment :order_items, :unit_price, '单价（促销后）'
    change_column_comment :order_items, :total_price, '小计（= 单价 × 数量，促销后）'

    # ========== commission_records 表字段注释 ==========
    change_column_comment :commission_records, :settled_at, '结算时间'
  end

  def down
    # 不回滚注释，保留即可
  end
end
