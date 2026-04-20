class ModifyOrdersForScalability < ActiveRecord::Migration[7.1]
  def change
    # 1. 修改 orders 表：shipping_type 默认值改为 null
    change_column_default :orders, :shipping_type, from: 0, to: nil
    change_column_null :orders, :shipping_type, true

    # 2. 修改 order_items 表：删除 order_id 外键，添加 order_no 字段
    # 先添加新字段
    add_column :order_items, :order_no, :string

    # 迁移数据：将 order_id 转换为 order_no
    reversible do |dir|
      dir.up do
        execute <<-SQL
          UPDATE order_items
          SET order_no = orders.order_no
          FROM orders
          WHERE order_items.order_id = orders.id
        SQL
      end
    end

    # 设置 order_no 为非空
    change_column_null :order_items, :order_no, false

    # 添加索引
    add_index :order_items, :order_no

    # 删除外键约束
    remove_foreign_key :order_items, :orders

    # 删除 order_id 列
    remove_column :order_items, :order_id, :bigint
  end
end
