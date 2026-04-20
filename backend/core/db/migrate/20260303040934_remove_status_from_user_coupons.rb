class RemoveStatusFromUserCoupons < ActiveRecord::Migration[7.1]
  def change
    # 移除包含 status 的复合索引
    remove_index :user_coupons, [:coupon_id, :status], if_exists: true
    remove_index :user_coupons, [:user_no, :status], if_exists: true

    # 移除 status 列（不再需要，状态由 order_id / locked_at / valid_until 推导）
    remove_column :user_coupons, :status, :integer, default: 0, null: false

    # 添加新索引以支持派生状态查询
    add_index :user_coupons, [:user_no, :order_id], name: 'index_user_coupons_on_user_no_and_order_id'
    add_index :user_coupons, :valid_until, name: 'index_user_coupons_on_valid_until', if_not_exists: true
  end
end
