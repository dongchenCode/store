class CreateAfterSaleTicketShipments < ActiveRecord::Migration[7.1]
  def change
    create_table :after_sale_ticket_shipments do |t|
      t.references :after_sale_ticket, null: false, foreign_key: true
      t.string :shipping_type, null: false, comment: "物流类型：return-退货 exchange-换货"
      t.string :shipping_company, null: false, comment: "物流公司编码"
      t.string :tracking_number, null: false, comment: "物流单号"
      t.integer :status, default: 0, null: false, comment: "状态：0-运输中 1-已签收 2-异常"
      t.string :status_text, comment: "物流状态文本"
      t.jsonb :tracking_data, default: {}, comment: "物流追踪数据"
      t.boolean :subscribed, default: false, comment: "是否已订阅推送"
      t.string :subscription_salt, comment: "订阅时的签名盐值"
      t.datetime :shipped_at, comment: "发货/寄回时间"

      t.timestamps
    end

    add_index :after_sale_ticket_shipments, [:shipping_company, :tracking_number], name: "idx_ast_shipments_company_tracking"
    add_index :after_sale_ticket_shipments, [:after_sale_ticket_id, :shipping_type], unique: true, name: "idx_ast_shipments_ticket_type"

    # 迁移现有数据
    reversible do |dir|
      dir.up do
        execute <<-SQL.squish
          INSERT INTO after_sale_ticket_shipments (after_sale_ticket_id, shipping_type, shipping_company, tracking_number, status_text, tracking_data, subscribed, subscription_salt, shipped_at, created_at, updated_at)
          SELECT id, 'return', return_shipping_company, return_tracking_number,
                 return_tracking_state, COALESCE(return_tracking_data, '{}'),
                 COALESCE(return_subscribed, false), return_subscription_salt,
                 returned_at, NOW(), NOW()
          FROM after_sale_tickets
          WHERE return_tracking_number IS NOT NULL AND return_tracking_number != ''
        SQL

        execute <<-SQL.squish
          INSERT INTO after_sale_ticket_shipments (after_sale_ticket_id, shipping_type, shipping_company, tracking_number, status_text, tracking_data, subscribed, subscription_salt, shipped_at, created_at, updated_at)
          SELECT id, 'exchange', exchange_shipping_company, exchange_tracking_number,
                 exchange_tracking_state, COALESCE(exchange_tracking_data, '{}'),
                 COALESCE(exchange_subscribed, false), exchange_subscription_salt,
                 exchange_shipped_at, NOW(), NOW()
          FROM after_sale_tickets
          WHERE exchange_tracking_number IS NOT NULL AND exchange_tracking_number != ''
        SQL
      end
    end

    # 移除旧列
    remove_column :after_sale_tickets, :return_tracking_number, :string
    remove_column :after_sale_tickets, :return_shipping_company, :string
    remove_column :after_sale_tickets, :return_tracking_data, :jsonb
    remove_column :after_sale_tickets, :return_tracking_state, :string
    remove_column :after_sale_tickets, :return_subscribed, :boolean
    remove_column :after_sale_tickets, :return_subscription_salt, :string
    remove_column :after_sale_tickets, :exchange_tracking_number, :string
    remove_column :after_sale_tickets, :exchange_shipping_company, :string
    remove_column :after_sale_tickets, :exchange_tracking_data, :jsonb
    remove_column :after_sale_tickets, :exchange_tracking_state, :string
    remove_column :after_sale_tickets, :exchange_subscribed, :boolean
    remove_column :after_sale_tickets, :exchange_subscription_salt, :string
  end
end
