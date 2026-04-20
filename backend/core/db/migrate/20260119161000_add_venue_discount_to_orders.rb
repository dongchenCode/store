# frozen_string_literal: true

class AddVenueDiscountToOrders < ActiveRecord::Migration[7.1]
  def change
    # 会场折扣金额
    add_column :orders, :venue_discount_amount, :decimal, precision: 10, scale: 2, default: 0.0, null: false

    # 会场折扣快照（保存折扣信息）
    add_column :orders, :venue_discount_snapshot, :jsonb, default: {}
  end
end
