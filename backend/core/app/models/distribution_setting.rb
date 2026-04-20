class DistributionSetting < ApplicationRecord
  validates :key, presence: true, uniqueness: true

  # 获取设置值
  def self.get(key, default = nil)
    setting = find_by(key: key)
    setting&.value || default
  end

  # 设置值
  def self.set(key, value, description: nil)
    setting = find_or_initialize_by(key: key)
    setting.value = value.to_s
    setting.description = description if description.present?
    setting.save!
    setting
  end

  # 获取分销规则优先级（已废弃，现在在会场级别设置）
  def self.rule_priority
    get('rule_priority', 'product')
  end

  # 获取最低提现金额
  def self.min_withdrawal_amount
    get('min_withdrawal_amount', '100').to_f
  end

  # 是否需要审核分销商申请
  def self.distributor_approval_required?
    get('distributor_approval_required', 'false') == 'true'
  end

  # 获取分销商最大层级（默认3级）
  def self.max_distributor_level
    get('max_distributor_level', '3').to_i
  end

  # 获取向上级分销商的分佣比例（默认30%）
  def self.parent_share_ratio
    get('parent_share_ratio', '30').to_f
  end
end
