class RefactorCommissionRecords < ActiveRecord::Migration[7.1]
  def up
    # 添加订单商品编号字段（先允许 null）
    add_column :commission_records, :order_item_no, :string, comment: '订单商品编号'

    # 添加商品维度金额字段
    add_column :commission_records, :item_amount, :decimal, precision: 10, scale: 2, null: false, default: 0, comment: '订单商品金额（扣除优惠后）'

    # 为现有记录生成临时值（基于 order_id，后续需要手动处理）
    execute <<-SQL
      UPDATE commission_records
      SET order_item_no = CONCAT('legacy-', id)
      WHERE order_item_no IS NULL
    SQL

    # 设置为 not null
    change_column_null :commission_records, :order_item_no, false
    add_index :commission_records, :order_item_no

    # 移除冗余字段（已在 snapshot 中保存）
    remove_index :commission_records, name: 'index_commission_records_on_rule_type_and_rule_id', if_exists: true
    remove_column :commission_records, :rule_id, :string
    remove_column :commission_records, :commission_type, :string
    remove_column :commission_records, :commission_value, :decimal
    remove_column :commission_records, :order_amount, :decimal
  end

  def down
    add_column :commission_records, :rule_id, :string
    add_column :commission_records, :commission_type, :string
    add_column :commission_records, :commission_value, :decimal, precision: 10, scale: 2
    add_column :commission_records, :order_amount, :decimal, precision: 10, scale: 2
    add_index :commission_records, [:rule_type, :rule_id], name: 'index_commission_records_on_rule_type_and_rule_id'

    remove_index :commission_records, :order_item_no, if_exists: true
    remove_column :commission_records, :order_item_no
    remove_column :commission_records, :item_amount
  end
end
