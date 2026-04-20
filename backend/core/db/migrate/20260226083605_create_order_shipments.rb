class CreateOrderShipments < ActiveRecord::Migration[7.1]
  def change
    create_table :order_shipments do |t|
      t.string :order_no, null: false, comment: '订单号'
      t.string :shipping_company, null: false, comment: '物流公司编码'
      t.string :shipping_no, null: false, comment: '物流单号'
      t.integer :status, default: 0, null: false, comment: '状态：0-运输中 1-已签收 2-异常'
      t.string :status_text, comment: '物流状态文本'
      t.jsonb :tracking_data, default: {}, comment: '物流追踪数据'
      t.boolean :subscribed, default: false, comment: '是否已订阅推送'
      t.string :subscription_salt, comment: '订阅时的签名盐值'
      t.text :remark, comment: '备注（如：包裹1、包裹2）'
      t.datetime :shipped_at, comment: '发货时间'
      t.datetime :signed_at, comment: '签收时间'

      t.timestamps
    end

    add_index :order_shipments, :order_no
    add_index :order_shipments, [:shipping_company, :shipping_no], unique: true, name: 'idx_shipments_company_no'
    add_index :order_shipments, :status
  end
end
