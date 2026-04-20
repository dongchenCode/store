# frozen_string_literal: true

# 售后工单物流跟踪异步任务：查询物流信息 + 订阅推送
# tracking_type: 'return'(退货物流) 或 'exchange'(换货物流)
class AfterSaleTrackingJob
  include Sidekiq::Job

  sidekiq_options queue: :default, retry: 3

  # @param ticket_id [Integer] 工单ID
  # @param tracking_type [String] 'return' 或 'exchange'
  def perform(ticket_id, tracking_type)
    ticket = AfterSaleTicket.find_by(id: ticket_id)
    return unless ticket

    shipment = ticket.after_sale_ticket_shipments.find_by(shipping_type: tracking_type)
    return unless shipment

    # 1. 实时查询物流信息
    query_result = Kuaidi100Service.realtime_query(
      company_code: shipment.shipping_company,
      tracking_no: shipment.tracking_number
    )

    if query_result[:success]
      shipment.update_tracking!(data: query_result[:data], state: query_result[:state], state_text: query_result[:state_text])
      Rails.logger.info "[AfterSaleTrackingJob] 工单 #{ticket.ticket_no} #{tracking_type} 物流查询成功, 状态: #{query_result[:state_text]}"
    else
      Rails.logger.warn "[AfterSaleTrackingJob] 工单 #{ticket.ticket_no} #{tracking_type} 物流查询失败: #{query_result[:message]}"
    end

    # 2. 订阅推送
    subscribe_tracking(ticket, shipment) unless shipment.subscribed?
  end

  private

  def subscribe_tracking(ticket, shipment)
    callback_url = build_callback_url
    return if callback_url.blank?

    result = Kuaidi100Service.subscribe(
      company_code: shipment.shipping_company,
      tracking_no: shipment.tracking_number,
      callback_url: callback_url
    )

    if result[:success] || result[:code] == '501'
      shipment.mark_subscribed!(salt: result[:salt])
      Rails.logger.info "[AfterSaleTrackingJob] 工单 #{ticket.ticket_no} #{shipment.shipping_type} 订阅推送成功"
    else
      Rails.logger.warn "[AfterSaleTrackingJob] 工单 #{ticket.ticket_no} #{shipment.shipping_type} 订阅推送失败: #{result[:message]}"
    end
  end

  def build_callback_url
    base_url = Settings.kuaidi100.callback_base_url.presence
    return "#{base_url}/api/callback/kuaidi100" if base_url.present?

    Rails.logger.warn "[AfterSaleTrackingJob] 未配置回调基础 URL (kuaidi100.callback_base_url)"
    nil
  end
end
