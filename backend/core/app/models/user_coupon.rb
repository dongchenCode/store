# frozen_string_literal: true

class UserCoupon < ApplicationRecord
  # 关联
  belongs_to :user, primary_key: :user_no, foreign_key: :user_no
  belongs_to :coupon
  belongs_to :order, optional: true

  # 验证
  validates :user_coupon_no, presence: true, uniqueness: true
  validates :coupon_no, presence: true
  validates :valid_from, presence: true
  validates :valid_until, presence: true

  # 回调
  before_validation :generate_user_coupon_no, on: :create
  before_validation :set_validity_period, on: :create
  before_create :set_coupon_snapshot

  # ========== 派生状态 ==========
  # 状态完全由 order_id, locked_at, valid_until 推导，不依赖 status 列
  #
  # 优先级：used > locked > expired > unused
  #   - order_id 存在        → used（已使用）
  #   - locked_at 存在       → locked（已锁定）
  #   - valid_until < now    → expired（已过期）
  #   - 其余                 → unused（未使用）

  STATUS_LABELS = {
    'unused'  => '未使用',
    'used'    => '已使用',
    'expired' => '已过期',
    'locked'  => '已锁定'
  }.freeze

  def status
    if order_id.present?
      'used'
    elsif locked_at.present?
      'locked'
    elsif valid_until < Time.current
      'expired'
    else
      'unused'
    end
  end

  def human_status
    STATUS_LABELS[status]
  end

  def unused?
    status == 'unused'
  end

  def used?
    status == 'used'
  end

  def expired?
    status == 'expired'
  end

  def locked?
    status == 'locked'
  end

  # 兼容枚举 API —— 供下拉选项使用
  def self.status_options_for_select
    STATUS_LABELS.map { |value, text| { value: value, text: text } }
  end

  # ========== 作用域 ==========
  scope :by_user, ->(user_id) { where(user_id: user_id) }

  # 可用：未关联订单 + 未锁定 + 在有效期内
  scope :available, -> {
    where(order_id: nil, locked_at: nil)
      .where('user_coupons.valid_from <= ? AND user_coupons.valid_until >= ?', Time.current, Time.current)
  }

  # 未使用（未关联订单 + 未锁定）
  scope :unused_coupons, -> {
    where(order_id: nil, locked_at: nil)
      .where('user_coupons.valid_until >= ?', Time.current)
  }

  # 已使用（有关联订单）
  scope :used_coupons, -> {
    where.not(order_id: nil)
  }

  # 已过期（未关联订单 + 未锁定 + 过了有效期）
  scope :expired_coupons, -> {
    where(order_id: nil, locked_at: nil)
      .where('user_coupons.valid_until < ?', Time.current)
  }

  # 已锁定
  scope :locked_coupons, -> {
    where.not(locked_at: nil).where(order_id: nil)
  }

  # ========== 类方法 ==========

  # 创建用户优惠券（用户主动领取）
  def self.receive_coupon(user:, coupon:)
    transaction do
      # 检查是否可领取
      unless coupon.can_receive?(user)
        raise ActiveRecord::RecordInvalid, '优惠券不可领取'
      end

      # 创建用户优惠券
      user_coupon = create!(
        user: user,
        coupon: coupon,
        coupon_no: coupon.coupon_no
      )

      # 增加领取数量
      coupon.increment_received!

      user_coupon
    end
  end

  # 商户定向发放优惠券
  def self.distribute_coupon(user:, coupon:, skip_limit: false)
    transaction do
      # 检查优惠券状态
      unless coupon.status_active? || coupon.status_draft?
        raise '优惠券状态不允许发放'
      end

      # 检查库存
      if coupon.total_quantity.present? && coupon.received_quantity >= coupon.total_quantity
        raise '优惠券库存不足'
      end

      # 检查用户领取限制（可选跳过）
      unless skip_limit
        if coupon.per_user_limit.present?
          user_count = UserCoupon.where(user: user, coupon: coupon).count
          if user_count >= coupon.per_user_limit
            raise "用户已达到领取上限（#{coupon.per_user_limit}张）"
          end
        end
      end

      # 创建用户优惠券
      user_coupon = create!(
        user: user,
        coupon: coupon,
        coupon_no: coupon.coupon_no
      )

      # 增加领取数量
      coupon.increment_received!

      user_coupon
    end
  end

  # 批量发放优惠券（user_nos 是 user_no 数组）
  def self.batch_distribute(user_ids:, coupon:, skip_limit: false)
    results = { success: [], failed: [] }

    user_ids.each do |user_no|
      user = User.find_by(user_no: user_no)
      unless user
        results[:failed] << { user_no: user_no, error: '用户不存在' }
        next
      end

      begin
        user_coupon = distribute_coupon(user: user, coupon: coupon, skip_limit: skip_limit)
        results[:success] << { user_no: user_no, user_coupon_id: user_coupon.id }
      rescue RuntimeError => e
        results[:failed] << { user_no: user_no, error: e.message }
      end
    end

    results
  end

  # ========== 实例方法 ==========

  # 检查是否可用
  def available?
    unused? && valid_from <= Time.current && valid_until >= Time.current
  end

  # 使用优惠券
  def use!(order)
    raise '优惠券不可用' unless available?

    transaction do
      update!(
        order: order,
        used_at: Time.current,
        locked_at: nil
      )

      coupon.increment_used!
    end
  end

  # 锁定优惠券（下单时）
  def lock!
    raise '优惠券不可用' unless available?

    update!(locked_at: Time.current)
  end

  # 解锁优惠券（取消订单时）
  def unlock!
    return unless locked?

    update!(locked_at: nil)
  end

  # 计算优惠金额
  def calculate_discount(order_amount)
    return 0 unless available?

    case coupon_snapshot['coupon_type']
    when 'amount_off'
      coupon_snapshot['discount_amount'].to_f
    when 'percentage_off'
      discount = order_amount * (1 - coupon_snapshot['discount_rate'].to_f / 10.0)
      max = coupon_snapshot['max_discount'].to_f
      max.positive? ? [discount, max].min : discount
    when 'fixed_amount'
      coupon_snapshot['discount_amount'].to_f
    when 'shipping_free'
      0 # 运费券由订单逻辑处理
    else
      0
    end
  end

  # 检查是否适用于订单
  def applicable_to_order?(order, items)
    return false unless available?

    # 提取商品ID和分类path
    product_ids = items.map(&:product_id)
    category_paths = items.map { |item| item.product_snapshot&.dig('category_path') }.compact

    applicable?(amount: order.order_items.sum(&:total_price), product_ids: product_ids, category_paths: category_paths)
  end

  # 统一的优惠券适用性检查
  # @param amount [BigDecimal, Float] 订单/购物车金额
  # @param product_ids [Array<String>] 商品ID列表
  # @param category_paths [Array<String>] 商品分类路径列表
  # @return [Boolean] 是否适用
  def applicable?(amount:, product_ids: [], category_paths: [])
    # 检查金额门槛
    min_amount = coupon_snapshot['min_amount'].to_f
    return false if min_amount.positive? && amount < min_amount

    # 检查使用范围
    scope_type = coupon_snapshot['scope_type']
    scope_data = coupon_snapshot['scope_data'] || {}

    case scope_type
    when 'all_products'
      true
    when 'category'
      coupon_category_paths = scope_data['category_paths'] || []
      category_paths.any? do |product_category|
        coupon_category_paths.any? { |path| product_category.to_s.start_with?(path) }
      end
    when 'specific_products'
      coupon_product_ids = scope_data['product_ids'] || []
      (product_ids.map(&:to_s) & coupon_product_ids.map(&:to_s)).any?
    else
      false
    end
  end

  private

  def generate_user_coupon_no
    return if user_coupon_no.present?

    loop do
      self.user_coupon_no = "UCN#{Time.current.strftime('%Y%m%d')}#{SecureRandom.hex(6).upcase}"
      break unless UserCoupon.exists?(user_coupon_no: user_coupon_no)
    end
  end

  def set_validity_period
    case coupon.validity_type
    when 'fixed_period'
      self.valid_from = coupon.valid_from
      self.valid_until = coupon.valid_until
    when 'relative_days'
      self.valid_from = Time.current
      self.valid_until = coupon.valid_days.days.from_now
    end
  end

  def set_coupon_snapshot
    self.coupon_snapshot = coupon.to_snapshot
  end
end
