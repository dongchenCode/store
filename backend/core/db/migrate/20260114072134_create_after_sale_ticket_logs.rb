class CreateAfterSaleTicketLogs < ActiveRecord::Migration[7.1]
  def change
    create_table :after_sale_ticket_logs do |t|
      t.references :after_sale_ticket, null: false, foreign_key: true

      # 操作人
      t.string :operator_type, null: false  # merchant / admin / system
      t.bigint :operator_id  # merchant_user_id 或 admin_user_id（system 时为空）

      # 操作类型
      t.string :action, null: false  # created, accepted, rejected, refunded, exchanged, closed, cancelled, commented

      # 操作内容
      t.text :content
      t.jsonb :images, default: []
      t.jsonb :metadata, default: {}  # 额外数据，如状态变更、退款金额等

      t.timestamps
    end

    add_index :after_sale_ticket_logs, [:operator_type, :operator_id]
  end
end
