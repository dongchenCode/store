class CreateUserCoupons < ActiveRecord::Migration[7.1]
  def change
    create_table :user_coupons do |t|
      # 关联
      t.references :user, null: false, foreign_key: true
      t.references :coupon, null: false, foreign_key: true
      t.references :order, null: true, foreign_key: { to_table: :orders, column: :order_id, primary_key: :id }
      t.string :coupon_no, null: false, comment: '优惠券编号（冗余，方便查询）'
      t.string :user_coupon_no, null: false, comment: '用户优惠券唯一编号', index: { unique: true }

      # 状态
      t.integer :status, null: false, default: 0, comment: '状态: 0-未使用, 1-已使用, 2-已过期, 3-已锁定'

      # 有效期（冗余存储，领取时计算）
      t.datetime :valid_from, null: false, comment: '有效期开始'
      t.datetime :valid_until, null: false, comment: '有效期结束'

      # 使用信息
      t.datetime :used_at, comment: '使用时间'
      t.datetime :locked_at, comment: '锁定时间（下单时锁定）'

      # 优惠券快照（防止模板被修改影响已领取的券）
      t.jsonb :coupon_snapshot, default: {}, null: false, comment: '优惠券数据快照'

      t.timestamps
    end

    add_index :user_coupons, [:user_id, :status]
    add_index :user_coupons, [:coupon_id, :status]
    add_index :user_coupons, :valid_until
    add_index :user_coupons, [:user_id, :coupon_no]
  end
end
