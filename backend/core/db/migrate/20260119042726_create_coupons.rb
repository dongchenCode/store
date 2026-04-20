class CreateCoupons < ActiveRecord::Migration[7.1]
  def change
    create_table :coupons do |t|
      # 基本信息
      t.references :merchant, null: false, foreign_key: true
      t.string :name, null: false, comment: '优惠券名称'
      t.text :description, comment: '优惠券描述'
      t.string :coupon_no, null: false, comment: '优惠券编号', index: { unique: true }

      # 优惠券类型和金额
      t.integer :coupon_type, null: false, default: 0, comment: '类型: 0-满减券, 1-折扣券, 2-立减券, 3-运费券'
      t.decimal :discount_amount, precision: 10, scale: 2, comment: '优惠金额（满减券、立减券、运费券）'
      t.decimal :discount_rate, precision: 5, scale: 2, comment: '折扣率（折扣券，如 8.5 表示 8.5折）'
      t.decimal :min_amount, precision: 10, scale: 2, comment: '最低消费金额（使用门槛）'
      t.decimal :max_discount, precision: 10, scale: 2, comment: '最高优惠金额（折扣券专用）'

      # 使用范围
      t.integer :scope_type, null: false, default: 0, comment: '范围类型: 0-全场, 1-指定品类, 2-指定商品'
      t.jsonb :scope_data, default: {}, comment: '范围数据（品类路径、商品ID等）'

      # 发放和库存
      t.integer :total_quantity, comment: '总发放数量（null 表示不限量）'
      t.integer :received_quantity, default: 0, null: false, comment: '已领取数量'
      t.integer :used_quantity, default: 0, null: false, comment: '已使用数量'
      t.integer :per_user_limit, default: 1, comment: '每人限领数量（null 表示不限）'

      # 有效期
      t.integer :validity_type, null: false, default: 0, comment: '有效期类型: 0-固定时间段, 1-领取后N天'
      t.datetime :valid_from, comment: '有效期开始（固定时间段）'
      t.datetime :valid_until, comment: '有效期结束（固定时间段）'
      t.integer :valid_days, comment: '领取后有效天数（相对时间）'

      # 状态和设置
      t.integer :status, null: false, default: 0, comment: '状态: 0-草稿, 1-进行中, 2-已暂停, 3-已结束'
      t.boolean :stackable, default: false, null: false, comment: '是否可叠加使用'

      t.timestamps
    end

    add_index :coupons, [:merchant_id, :status]
    add_index :coupons, :coupon_type
    add_index :coupons, :valid_until
  end
end
