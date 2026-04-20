class CreateCommissionRecords < ActiveRecord::Migration[7.1]
  def change
    create_table :commission_records do |t|
      t.bigint :order_id, null: false, comment: '订单ID'
      t.bigint :distributor_id, null: false, comment: '分销商ID'
      t.integer :level, null: false, comment: '分销层级（1或2）'

      t.string :rule_type, null: false, comment: '规则来源类型（Product/Venue）'
      t.string :rule_id, comment: '规则来源ID'

      t.string :commission_type, null: false, comment: '佣金类型（fixed/percent）'
      t.decimal :commission_value, precision: 10, scale: 2, null: false, comment: '佣金计算值'
      t.decimal :commission_amount, precision: 10, scale: 2, null: false, comment: '实际佣金金额'

      t.decimal :order_amount, precision: 10, scale: 2, null: false, comment: '订单金额'

      t.string :status, default: 'pending', null: false, comment: '状态（pending/settled/cancelled）'
      t.datetime :settled_at, comment: '结算时间'

      t.jsonb :snapshot, default: {}, comment: '规则快照'

      t.timestamps
    end

    add_index :commission_records, :order_id
    add_index :commission_records, :distributor_id
    add_index :commission_records, :status
    add_index :commission_records, [:rule_type, :rule_id]
  end
end
