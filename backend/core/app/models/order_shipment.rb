# frozen_string_literal: true

# 订单包裹（一个订单可以有多个包裹）
class OrderShipment < ApplicationRecord
  belongs_to :order, primary_key: :order_no, foreign_key: :order_no

  # 状态枚举
  enum :status, {
    in_transit: 0,  # 运输中
    signed: 1,      # 已签收
    abnormal: 2     # 异常
  }

  # === 验证 ===
  validates :order_no, presence: true
  validates :shipping_company, presence: true
  validates :shipping_no, presence: true
  validates :shipping_no, uniqueness: { scope: :shipping_company, message: '该物流单号已存在' }

  # === 回调 ===
  before_create :set_shipped_at

  # === 作用域 ===
  scope :recent, -> { order(created_at: :desc) }
  scope :not_signed, -> { where.not(status: :signed) }

  # 获取快递公司名称
  def shipping_company_name
    return nil if shipping_company.blank?
    ExpressCompany.find_by(code: shipping_company)&.name || shipping_company
  end

  # 更新物流信息
  def update_tracking!(data:, state:, state_text:)
    attrs = {
      tracking_data: data,
      status_text: state_text
    }

    # 根据状态判断，以 Kuaidi100Service 定义为准
    state_str = state.to_s
    if Kuaidi100Service::SIGNED_STATES.include?(state_str)
      attrs[:status] = :signed
      attrs[:signed_at] = Time.current unless signed_at.present?
    elsif Kuaidi100Service::ABNORMAL_STATES.include?(state_str)
      attrs[:status] = :abnormal
    else
      attrs[:status] = :in_transit
    end

    update!(attrs)
  end

  # 标记为已订阅推送
  def mark_subscribed!(salt:)
    update!(subscribed: true, subscription_salt: salt)
  end

  private

  def set_shipped_at
    self.shipped_at ||= Time.current
  end
end
