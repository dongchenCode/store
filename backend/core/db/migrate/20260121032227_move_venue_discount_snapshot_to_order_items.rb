class MoveVenueDiscountSnapshotToOrderItems < ActiveRecord::Migration[7.1]
  def up
    # 1. 给 order_items 添加 venue_discount_snapshot 字段
    add_column :order_items, :venue_discount_snapshot, :jsonb, default: {}, comment: '会场折扣规则快照'

    # 2. 迁移数据：从 orders.venue_discount_snapshot 中根据 venue_no 提取对应快照
    execute <<-SQL
      UPDATE order_items
      SET venue_discount_snapshot = COALESCE(
        orders.venue_discount_snapshot -> order_items.venue_no,
        '{}'::jsonb
      )
      FROM orders
      WHERE order_items.order_no = orders.order_no
        AND order_items.venue_no IS NOT NULL
        AND order_items.venue_no != ''
    SQL

    # 3. 移除 orders 表的 venue_discount_snapshot 字段
    remove_column :orders, :venue_discount_snapshot
  end

  def down
    # 1. 恢复 orders 表的 venue_discount_snapshot 字段
    add_column :orders, :venue_discount_snapshot, :jsonb, default: {}

    # 2. 从 order_items 汇总回 orders（按 venue_no 聚合）
    # 这里简化处理，不完美还原
    execute <<-SQL
      UPDATE orders
      SET venue_discount_snapshot = (
        SELECT jsonb_object_agg(venue_no, venue_discount_snapshot)
        FROM order_items
        WHERE order_items.order_no = orders.order_no
          AND order_items.venue_no IS NOT NULL
          AND order_items.venue_no != ''
          AND order_items.venue_discount_snapshot != '{}'::jsonb
      )
    SQL

    # 3. 移除 order_items 的 venue_discount_snapshot 字段
    remove_column :order_items, :venue_discount_snapshot
  end
end
