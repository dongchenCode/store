# frozen_string_literal: true

class AfterSaleTicketShipment < ApplicationRecord
  belongs_to :after_sale_ticket

  # 状态枚举
  enum :status, {
    in_transit: 0,  # 运输中
    signed: 1,      # 已签收
    abnormal: 2     # 异常
  }

  # === 验证 ===
  validates :shipping_type, presence: true, inclusion: { in: %w[return exchange] }
  validates :shipping_company, presence: true
  validates :tracking_number, presence: true
  validates :shipping_type, uniqueness: { scope: :after_sale_ticket_id }

  # === 回调 ===
  before_create :set_shipped_at

  # === 作用域 ===
  scope :returns, -> { where(shipping_type: 'return') }
  scope :exchanges, -> { where(shipping_type: 'exchange') }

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

    state_str = state.to_s
    if Kuaidi100Service::SIGNED_STATES.include?(state_str)
      attrs[:status] = :signed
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
