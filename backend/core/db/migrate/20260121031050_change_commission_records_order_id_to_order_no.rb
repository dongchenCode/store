class ChangeCommissionRecordsOrderIdToOrderNo < ActiveRecord::Migration[7.1]
  def up
    # 1. 添加 order_no 字段
    add_column :commission_records, :order_no, :string, comment: '订单编号'

    # 2. 迁移数据：从 orders 表查找 order_no
    execute <<-SQL
      UPDATE commission_records
      SET order_no = orders.order_no
      FROM orders
      WHERE commission_records.order_id = orders.id
    SQL

    # 3. 设置 NOT NULL
    change_column_null :commission_records, :order_no, false

    # 4. 添加索引
    add_index :commission_records, :order_no

    # 5. 移除 order_id 字段和索引
    remove_index :commission_records, :order_id
    remove_column :commission_records, :order_id
  end

  def down
    # 1. 添加 order_id 字段
    add_column :commission_records, :order_id, :bigint

    # 2. 迁移数据：从 orders 表查找 id
    execute <<-SQL
      UPDATE commission_records
      SET order_id = orders.id
      FROM orders
      WHERE commission_records.order_no = orders.order_no
    SQL

    # 3. 设置 NOT NULL
    change_column_null :commission_records, :order_id, false

    # 4. 添加索引
    add_index :commission_records, :order_id

    # 5. 移除 order_no 字段和索引
    remove_index :commission_records, :order_no
    remove_column :commission_records, :order_no
  end
end
