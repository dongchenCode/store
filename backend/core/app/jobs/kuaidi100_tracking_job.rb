# frozen_string_literal: true

# 包裹发货后异步执行：查询物流信息 + 订阅推送
class Kuaidi100TrackingJob
  include Sidekiq::Job

  sidekiq_options queue: :default, retry: 3

  # @param shipment_id [Integer] 包裹ID
  def perform(shipment_id)
    shipment = OrderShipment.find_by(id: shipment_id)
    return unless shipment
    return if shipment.shipping_company.blank? || shipment.shipping_no.blank?

    order = shipment.order
    return unless order

    # 1. 实时查询一次物流信息
    query_result = Kuaidi100Service.realtime_query(
      company_code: shipment.shipping_company,
      tracking_no: shipment.shipping_no,
      phone: extract_phone(order)
    )

    if query_result[:success]
      shipment.update_tracking!(
        data: query_result[:data],
        state: query_result[:state],
        state_text: query_result[:state_text]
      )
      Rails.logger.info "[Kuaidi100TrackingJob] 包裹 #{shipment.id} 物流查询成功, 状态: #{query_result[:state_text]}"
    else
      Rails.logger.warn "[Kuaidi100TrackingJob] 包裹 #{shipment.id} 物流查询失败: #{query_result[:message]}"
    end

    # 2. 订阅推送（如果尚未订阅）
    subscribe_tracking(shipment, order) unless shipment.subscribed?
  end

  private

  def subscribe_tracking(shipment, order)
    callback_url = build_callback_url
    return if callback_url.blank?

    result = Kuaidi100Service.subscribe(
      company_code: shipment.shipping_company,
      tracking_no: shipment.shipping_no,
      callback_url: callback_url,
      phone: extract_phone(order)
    )

    if result[:success] || result[:code] == '501' # 501 表示重复订阅，也算成功
      shipment.mark_subscribed!(salt: result[:salt])
      Rails.logger.info "[Kuaidi100TrackingJob] 包裹 #{shipment.id} 订阅推送成功"
    else
      Rails.logger.warn "[Kuaidi100TrackingJob] 包裹 #{shipment.id} 订阅推送失败: #{result[:message]}"
    end
  end

  def extract_phone(order)
    # 从收货地址中提取电话号码
    order.shipping_address&.dig('phone')
  end

  def build_callback_url
    # 使用 Settings 中配置的回调 URL 基础地址
    base_url = Settings.kuaidi100.callback_base_url.presence
    return "#{base_url}/api/callback/kuaidi100" if base_url.present?

    Rails.logger.warn "[Kuaidi100TrackingJob] 未配置回调基础 URL (kuaidi100.callback_base_url)"
    nil
  end
end
