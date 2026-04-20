class MigrateOrderShippingDataToShipments < ActiveRecord::Migration[7.1]
  def up
    # 将已有的发货数据迁移到 order_shipments 表
    execute <<-SQL
      INSERT INTO order_shipments (order_no, shipping_company, shipping_no, status, status_text, tracking_data, subscribed, shipped_at, created_at, updated_at)
      SELECT
        order_no,
        shipping_company,
        shipping_no,
        CASE
          WHEN shipping_status IN ('签收', '正常签收', '代收签收', '快递柜签收', '驿站签收', '本人签收', '直接签收') THEN 1
          WHEN shipping_status IN ('疑难', '超时', '超区', '疑难件', '拒收', '破损', '丢失', '退签', '拒签', '退回') THEN 2
          ELSE 0
        END as status,
        shipping_status,
        COALESCE(shipping_data, '{}'::jsonb),
        COALESCE(shipping_subscribed, false),
        shipped_at,
        NOW(),
        NOW()
      FROM orders
      WHERE shipping_no IS NOT NULL
        AND shipping_no != ''
        AND shipping_company IS NOT NULL
        AND shipping_company != ''
    SQL
  end

  def down
    # 回滚时清空 order_shipments 表（数据在 orders 表仍有备份）
    execute "TRUNCATE order_shipments"
  end
end
