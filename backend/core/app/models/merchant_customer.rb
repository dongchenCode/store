# frozen_string_literal: true

class MerchantCustomer < ApplicationRecord
  belongs_to :merchant
  belongs_to :user, primary_key: :user_no, foreign_key: :user_no

  # 验证
  validates :merchant_id, uniqueness: { scope: :user_no, message: '已关联该客户' }

  # 作用域
  scope :recent, -> { order(last_order_at: :desc) }

  # 更新统计信息
  def update_stats!
    orders = Order.where(merchant: merchant, user_no: user_no)
    update!(
      orders_count: orders.count,
      total_amount: orders.sum(:total_amount),
      last_order_at: orders.maximum(:created_at)
    )
  end

  # 通过订单创建或更新关联
  def self.create_or_update_from_order!(order)
    mc = find_or_initialize_by(merchant_id: order.merchant_id, user_no: order.user_no)
    mc.orders_count = Order.where(merchant_id: order.merchant_id, user_no: order.user_no).count
    mc.total_amount = Order.where(merchant_id: order.merchant_id, user_no: order.user_no).sum(:total_amount)
    mc.last_order_at = order.created_at
    mc.save!
    mc
  end
end
