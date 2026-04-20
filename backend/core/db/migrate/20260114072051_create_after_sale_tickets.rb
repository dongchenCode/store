class CreateAfterSaleTickets < ActiveRecord::Migration[7.1]
  def change
    create_table :after_sale_tickets do |t|
      t.string :ticket_no, null: false, index: { unique: true }  # 工单编号
      t.references :order, null: false, foreign_key: true
      t.references :merchant, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true  # 客户

      # 发起方
      t.string :initiator_type, null: false  # merchant / admin
      t.bigint :initiator_id  # merchant_user_id 或 admin_user_id

      # 诉求类型：退货退款、换货、仅退款、补发、其他
      t.integer :request_type, null: false, default: 0

      # 状态：待处理、处理中、待退货、已退货、已换货、已退款、已完结、已取消
      t.integer :status, null: false, default: 0

      # 诉求描述
      t.text :description
      t.jsonb :images, default: []  # 图片列表

      # 处理结果
      t.integer :resolution_type  # 处理类型：换货、退货退款、补发、拒绝
      t.text :resolution_note     # 处理说明
      t.decimal :refund_amount, precision: 10, scale: 2  # 退款金额

      # 处理人
      t.string :handler_type      # merchant / admin
      t.bigint :handler_id        # merchant_user_id 或 admin_user_id
      t.datetime :handled_at      # 处理时间
      t.datetime :closed_at       # 完结时间

      t.timestamps
    end

    add_index :after_sale_tickets, :status
    add_index :after_sale_tickets, :request_type
    add_index :after_sale_tickets, [:initiator_type, :initiator_id]
    add_index :after_sale_tickets, [:handler_type, :handler_id]
  end
end
