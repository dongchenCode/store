# frozen_string_literal: true

class AddShippingDataToOrders < ActiveRecord::Migration[7.1]
  def change
    add_column :orders, :shipping_data, :jsonb, comment: '物流信息快照（快递100返回的物流数据）'
    add_column :orders, :shipping_status, :string, comment: '物流状态'
    add_column :orders, :shipping_subscribed, :boolean, default: false, comment: '是否已订阅快递100推送'
  end
end
