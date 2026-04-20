# frozen_string_literal: true

class Coupon < ApplicationRecord
  include EnumTranslatable

  # 关联
  belongs_to :merchant
  has_many :user_coupons, dependent: :destroy

  # 枚举
  enum :coupon_type, {
    amount_off: 0,      # 满减券
    percentage_off: 1,  # 折扣券
    fixed_amount: 2,    # 立减券
    shipping_free: 3    # 运费券
  }, prefix: true

  enum :scope_type, {
    all_products: 0,    # 全场
    category: 1,        # 指定品类
    specific_products: 2 # 指定商品
  }, prefix: true

  enum :validity_type, {
    fixed_period: 0,    # 固定时间段
    relative_days: 1    # 领取后N天
  }, prefix: true

  enum :status, {
    draft: 0,           # 草稿
    active: 1,          # 进行中
    paused: 2,          # 已暂停
    finished: 3         # 已结束
  }, prefix: true

  # 使用场景（方便前端按场景获取不同优惠券模板）
  enum :scene, {
    general: 0,         # 通用领取（活动页/商品页点击领取）
    new_user: 1,        # 新用户注册赠送
    activity: 2,        # 活动赠送（促销活动、节日活动等）
    targeted: 3         # 定向发放（针对沉睡用户/未支付订单用户）
  }, prefix: true

  # 枚举翻译
  translates_enum :coupon_type, :scope_type, :validity_type, :status, :scene

  # 验证
  validates :name, presence: true
  validates :coupon_no, presence: true, uniqueness: true
  validates :coupon_type, presence: true
  validates :scope_type, presence: true
  validates :validity_type, presence: true
  validates :status, presence: true

  validate :validate_discount_value
  validate :validate_validity_settings
  validate :validate_scope_data

  # 回调
  before_validation :generate_coupon_no, on: :create
  before_save :ensure_scope_data

  # 作用域
  scope :active_coupons, -> { where(status: :active) }
  scope :by_merchant, ->(merchant_id) { where(merchant_id: merchant_id) }
  scope :by_scene, ->(scene) { where(scene: scene) }
  scope :valid_now, -> {
    where(validity_type: :fixed_period)
      .where('valid_from <= ? AND valid_until >= ?', Time.current, Time.current)
  }
  scope :available, -> {
    active_coupons.where('total_quantity IS NULL OR received_quantity < total_quantity')
  }
  # 按场景获取可领取的优惠券
  scope :available_for_scene, ->(scene) {
    available.by_scene(scene)
  }

  # ========== 实例方法 ==========

  # 生成快照数据（用于用户领取时存储）
  def to_snapshot
    {
      name: name,
      description: description,
      coupon_type: coupon_type,
      discount_amount: discount_amount&.to_f,
      discount_rate: discount_rate&.to_f,
      min_amount: min_amount&.to_f,
      max_discount: max_discount&.to_f,
      scope_type: scope_type,
      scope_data: scope_data,
      stackable: stackable
    }
  end

  # 检查是否可领取
  def can_receive?(user)
    return false unless status_active?
    return false if total_quantity.present? && received_quantity >= total_quantity

    if per_user_limit.present?
      received_count = user_coupons.where(user: user).count
      return false if received_count >= per_user_limit
    end

    true
  end

  # 增加领取数量
  def increment_received!
    increment!(:received_quantity)
  end

  # 增加使用数量
  def increment_used!
    increment!(:used_quantity)
  end

  # 检查是否可用于订单
  def applicable_to_order?(order, items)
    # 检查金额门槛
    return false if min_amount.present? && order.product_amount < min_amount

    # 检查使用范围
    case scope_type
    when 'all_products'
      true
    when 'category'
      items.any? { |item| item_in_category?(item) }
    when 'specific_products'
      items.any? { |item| item_in_products?(item) }
    else
      false
    end
  end

  # 计算优惠金额
  def calculate_discount(order_amount)
    case coupon_type
    when 'amount_off'
      # 满减券
      discount_amount.to_f
    when 'percentage_off'
      # 折扣券
      discount = order_amount * (1 - discount_rate.to_f / 10.0)
      max_discount.present? ? [discount, max_discount.to_f].min : discount
    when 'fixed_amount'
      # 立减券
      discount_amount.to_f
    when 'shipping_free'
      # 运费券（由订单逻辑处理）
      0
    else
      0
    end
  end

  # 剩余数量
  def remaining_quantity
    return nil if total_quantity.nil?

    [total_quantity - received_quantity, 0].max
  end

  private

  def generate_coupon_no
    return if coupon_no.present?

    loop do
      self.coupon_no = "CPN#{Time.current.strftime('%Y%m%d')}#{SecureRandom.hex(4).upcase}"
      break unless Coupon.exists?(coupon_no: coupon_no)
    end
  end

  def ensure_scope_data
    self.scope_data ||= {}
  end

  def validate_discount_value
    case coupon_type
    when 'amount_off', 'fixed_amount', 'shipping_free'
      if discount_amount.blank? || discount_amount <= 0
        errors.add(:discount_amount, '必须大于0')
      end
    when 'percentage_off'
      if discount_rate.blank? || discount_rate <= 0 || discount_rate >= 10
        errors.add(:discount_rate, '必须在0到10之间（如8.5表示8.5折）')
      end
    end
  end

  def validate_validity_settings
    case validity_type
    when 'fixed_period'
      if valid_from.blank? || valid_until.blank?
        errors.add(:base, '固定时间段必须设置开始和结束时间')
      elsif valid_from >= valid_until
        errors.add(:base, '开始时间必须早于结束时间')
      end
    when 'relative_days'
      if valid_days.blank? || valid_days <= 0
        errors.add(:valid_days, '必须大于0')
      end
    end
  end

  def validate_scope_data
    return if scope_type == 'all_products'

    if scope_data.blank?
      errors.add(:scope_data, '必须设置使用范围')
      return
    end

    case scope_type
    when 'category'
      unless scope_data['category_paths'].is_a?(Array) && scope_data['category_paths'].any?
        errors.add(:scope_data, '必须设置至少一个品类')
      end
    when 'specific_products'
      unless scope_data['product_ids'].is_a?(Array) && scope_data['product_ids'].any?
        errors.add(:scope_data, '必须设置至少一个商品')
      end
    end
  end

  def item_in_category?(item)
    return false unless scope_data['category_paths'].present?

    product_category = item.product_snapshot['category_path']
    return false if product_category.blank?

    scope_data['category_paths'].any? do |category_path|
      product_category.start_with?(category_path)
    end
  end

  def item_in_products?(item)
    return false unless scope_data['product_ids'].present?

    scope_data['product_ids'].include?(item.product_id)
  end
end
