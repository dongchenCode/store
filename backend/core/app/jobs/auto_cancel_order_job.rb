# frozen_string_literal: true

# 订单超时自动取消任务
# 下单后 15 分钟内未支付，自动取消订单并恢复库存和优惠券
class AutoCancelOrderJob
  include Sidekiq::Job

  sidekiq_options queue: :default, retry: 3

  # @param order_id [Integer] 订单 ID
  def perform(order_id)
    order = Order.find_by(id: order_id)
    return unless order
    return unless order.pending_payment?

    order.cancel!
    Rails.logger.info "[AutoCancelOrderJob] Order #{order.order_no} auto-cancelled (unpaid for 15 minutes)"
  rescue RuntimeError => e
    Rails.logger.error "[AutoCancelOrderJob] Failed to cancel order #{order_id}: #{e.message}"
  end
end
