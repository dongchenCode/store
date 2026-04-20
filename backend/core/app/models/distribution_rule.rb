class DistributionRule < ApplicationRecord
  # 规则目标类型
  TARGET_TYPES = %w[Product Venue].freeze

  # 佣金类型
  COMMISSION_TYPES = %w[fixed percent].freeze

  # 验证
  validates :target_type, presence: true, inclusion: { in: TARGET_TYPES }
  validates :target_id, presence: true
  validates :commission_type, presence: true, inclusion: { in: COMMISSION_TYPES }
  validates :commission_value, presence: true, numericality: { greater_than_or_equal_to: 0 }

  # 验证百分比不超过100
  validate :validate_percent_value

  # 验证时间范围
  validate :validate_time_range

  # 作用域
  scope :enabled, -> { where(enabled: true) }
  scope :for_product, ->(product_ids) {
    ids = Array(product_ids).map(&:to_s)
    where(target_type: 'Product', target_id: ids)
  }
  scope :for_venue, ->(venue_id) { where(target_type: 'Venue', target_id: venue_id.to_s) }
  scope :active, -> {
    enabled.where('(start_at IS NULL OR start_at <= ?) AND (end_at IS NULL OR end_at >= ?)',
                  Time.current, Time.current)
  }

  # 检查规则是否在有效期内
  def in_period?
    return false unless enabled?
    return true if start_at.nil? && end_at.nil?

    now = Time.current
    (start_at.nil? || start_at <= now) && (end_at.nil? || end_at >= now)
  end

  # 计算总推广佣金（用于奖励分销商）
  def calculate_total_commission(amount:)
    return 0 unless in_period?

    case commission_type
    when 'fixed'
      commission_value
    when 'percent'
      (amount * commission_value / 100).round(2)
    else
      0
    end
  end

  # 获取规则快照
  def snapshot
    {
      target_type: target_type,
      target_id: target_id,
      commission_type: commission_type,
      commission_value: commission_value,
      start_at: start_at,
      end_at: end_at
    }
  end

  private

  def validate_percent_value
    if commission_type == 'percent' && commission_value > 100
      errors.add(:commission_value, '百分比不能超过100')
    end
  end

  def validate_time_range
    return if start_at.nil? || end_at.nil?

    if start_at >= end_at
      errors.add(:end_at, '结束时间必须晚于开始时间')
    end
  end
end
