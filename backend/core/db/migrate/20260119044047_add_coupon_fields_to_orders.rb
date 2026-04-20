class AddCouponFieldsToOrders < ActiveRecord::Migration[7.1]
  def change
    # 优惠券关联
    add_reference :orders, :user_coupon, null: true, foreign_key: true

    # 优惠金额
    add_column :orders, :discount_amount, :decimal, precision: 10, scale: 2, default: 0.0, null: false

    # 优惠券快照（用于展示）
    add_column :orders, :coupon_snapshot, :jsonb, default: {}
  end
end
