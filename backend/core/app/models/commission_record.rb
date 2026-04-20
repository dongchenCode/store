class CommissionRecord < ApplicationRecord
  # 状态
  STATUSES = %w[pending settled cancelled].freeze

  # 规则来源类型
  RULE_TYPES = %w[Product Venue].freeze

  # 关联
  belongs_to :order, primary_key: :order_no, foreign_key: :order_no
  belongs_to :order_item, primary_key: :order_item_no, foreign_key: :order_item_no, optional: true
  belongs_to :distributor, class_name: 'User', primary_key: :user_no, foreign_key: :distributor_no

  # 验证
  validates :order_no, presence: true

  validates :level, presence: true, inclusion: { in: [1, 2, 3] }
  validates :order_item_no, presence: true
  validates :item_amount, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :commission_amount, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :rule_type, presence: true, inclusion: { in: RULE_TYPES }

  # 作用域
  scope :pending, -> { where(status: 'pending') }
  scope :settled, -> { where(status: 'settled') }
  scope :cancelled, -> { where(status: 'cancelled') }
  scope :for_distributor, ->(distributor_id) { where(distributor_id: distributor_id) }
  scope :level1, -> { where(level: 1) }
  scope :level2, -> { where(level: 2) }

  # 从 snapshot 获取佣金类型
  def commission_type
    snapshot&.dig('commission_type')
  end

  # 从 snapshot 获取佣金值
  def commission_value
    snapshot&.dig('commission_value')
  end

  # 结算佣金
  def settle!
    return false unless status == 'pending'

    ActiveRecord::Base.transaction do
      update!(status: 'settled', settled_at: Time.current)

      # 更新分销商的佣金余额
      distributor.increment!(:total_commission_earned, commission_amount)
      distributor.increment!(:available_commission, commission_amount)
    end

    true
  rescue => e
    Rails.logger.error("Failed to settle commission: #{e.message}")
    false
  end

  # 取消佣金
  def cancel!
    return false unless status == 'pending'

    update(status: 'cancelled')
  end

  # 状态文本（使用 i18n）
  def human_status
    I18n.t("enums.commission_record.status.#{status}", default: status)
  end
end
