# frozen_string_literal: true

class AutoCompleteOrdersJob
  include Sidekiq::Job

  sidekiq_options queue: :default, retry: 3

  # 自动完成已收货超过 10 天的订单
  # 每天凌晨 1 点执行
  def perform
    # 查找已收货超过 10 天的订单
    orders = Order.received.where('received_at < ?', 10.days.ago)

    completed_count = 0
    failed_count = 0

    orders.find_each do |order|
      order.complete!
      completed_count += 1
    rescue RuntimeError => e
      failed_count += 1
      Rails.logger.error "[AutoCompleteOrdersJob] Failed to complete order #{order.order_no}: #{e.message}"
    end

    Rails.logger.info "[AutoCompleteOrdersJob] Completed: #{completed_count}, Failed: #{failed_count}"
  end
end
