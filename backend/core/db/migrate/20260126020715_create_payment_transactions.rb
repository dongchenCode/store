# frozen_string_literal: true

class CreatePaymentTransactions < ActiveRecord::Migration[7.1]
  def change
    create_table :payment_transactions do |t|
      # 关联信息
      t.string :order_no, null: false, comment: '订单号'
      t.string :transaction_no, null: false, comment: '交易流水号'

      # 交易信息
      t.integer :transaction_type, null: false, default: 0, comment: '交易类型: 0=支付 1=退款'
      t.integer :payment_method, null: false, default: 0, comment: '支付方式: 0=禄鸣 1=微信'
      t.integer :amount_cents, null: false, comment: '交易金额(分)'
      t.integer :status, null: false, default: 0, comment: '状态: 0=待处理 1=成功 2=失败'

      # 追踪信息
      t.string :request_id, null: false, comment: '请求ID，用于日志追踪'
      t.string :channel_transaction_no, comment: '渠道返回的交易号'

      # 请求/响应记录
      t.jsonb :request_params, default: {}, comment: '请求参数'
      t.jsonb :response_data, default: {}, comment: '响应数据'
      t.string :error_message, comment: '错误信息'

      # 额外信息
      t.string :remark, comment: '备注'
      t.references :operator, polymorphic: true, comment: '操作人'

      t.timestamps
    end

    add_index :payment_transactions, :order_no
    add_index :payment_transactions, :transaction_no, unique: true
    add_index :payment_transactions, :request_id
    add_index :payment_transactions, :transaction_type
    add_index :payment_transactions, :payment_method
    add_index :payment_transactions, :status
    add_index :payment_transactions, :created_at
  end
end
