# frozen_string_literal: true

class Venue < ApplicationRecord
  # 关联
  belongs_to :merchant, optional: true
  has_many :venue_products, primary_key: :venue_no, foreign_key: :venue_no, dependent: :destroy
  has_one :distribution_rule, -> { where(target_type: 'Venue') },
          class_name: 'DistributionRule',
          primary_key: :venue_no,
          foreign_key: :target_id,
          dependent: :destroy

  # 状态枚举
  enum :status, {
    inactive: 0,  # 未启用
    active: 1     # 已启用
  }, default: :inactive

  # 板块枚举（客户端展示区域）
  SECTIONS = {
    'home' => '首页',
    'home_featured' => '首页主推',
    'cart_recommend' => '购物车推荐',
    'profile_recommend' => '个人中心推荐'
  }.freeze

  # 折扣类型枚举
  DISCOUNT_TYPES = {
    'amount_off' => '满减',      # 满多少金额减多少金额
    'percent_off' => '满件折'    # 满多少件打几折
  }.freeze

  # 回调
  before_create :generate_venue_no

  # 验证
  validates :name, presence: true
  validates :section, presence: true, inclusion: { in: SECTIONS.keys }
  validates :venue_no, uniqueness: true, allow_nil: true
  validates :merchant_id, presence: true, on: :create

  # 作用域
  scope :active, -> { where(status: :active) }
  scope :by_section, ->(section) { where(section: section) }
  scope :by_merchant, ->(merchant_id) { where(merchant_id: merchant_id) }
  scope :ordered, -> { order(sort_order: :asc, created_at: :desc) }

  # 获取板块名称
  def section_name
    SECTIONS[section]
  end

  # 获取关联商品数量
  def products_count
    venue_products.count
  end

  # 获取关联的商品（从 MongoDB），只返回上架的商品
  def products
    product_ids = venue_products.order(sort_order: :asc).pluck(:product_id)
    return [] if product_ids.blank?

    # 只查询上架的商品，保持排序顺序
    products_hash = Product.active.where(:id.in => product_ids).index_by { |p| p.id.to_s }
    product_ids.map { |id| products_hash[id] }.compact
  end

  # 添加商品到会场
  def add_product(product_id, sort_order: 0)
    venue_products.find_or_create_by!(product_id: product_id.to_s) do |vp|
      vp.sort_order = sort_order
    end
  end

  # 从会场移除商品
  def remove_product(product_id)
    venue_products.where(product_id: product_id.to_s).destroy_all
  end

  # 批量设置商品（替换现有商品）
  def set_products(product_ids)
    transaction do
      venue_products.destroy_all
      product_ids.each_with_index do |product_id, index|
        venue_products.create!(product_id: product_id.to_s, sort_order: index)
      end
    end
  end

  # ========== 折扣相关方法 ==========

  # 获取折扣类型名称
  def discount_type_name
    DISCOUNT_TYPES[discount_type]
  end

  # 检查折扣是否在有效期内
  def discount_in_period?
    return true if discount_start_at.nil? && discount_end_at.nil?

    now = Time.current
    (discount_start_at.nil? || now >= discount_start_at) &&
      (discount_end_at.nil? || now <= discount_end_at)
  end

  # 检查折扣是否有效（启用且在有效期内）
  def discount_active?
    discount_enabled? && discount_type.present? && discount_in_period?
  end

  # 检查是否满足折扣条件
  # @param total_amount [BigDecimal] 商品总金额（用于满减）
  # @param total_quantity [Integer] 商品总数量（用于满件折）
  def discount_applicable?(total_amount: 0, total_quantity: 0)
    return false unless discount_active?
    return false if discount_threshold.blank? || discount_threshold <= 0

    case discount_type
    when 'amount_off'
      total_amount >= discount_threshold
    when 'percent_off'
      total_quantity >= discount_threshold.to_i
    else
      false
    end
  end

  # 计算折扣金额
  # @param total_amount [BigDecimal] 商品总金额
  # @param total_quantity [Integer] 商品总数量
  # @return [BigDecimal] 折扣金额
  def calculate_discount(total_amount: 0, total_quantity: 0)
    return 0 unless discount_applicable?(total_amount: total_amount, total_quantity: total_quantity)
    return 0 if discount_value.blank? || discount_value <= 0

    case discount_type
    when 'amount_off'
      # 满减：直接减去固定金额，但不能超过商品总金额
      [discount_value, total_amount].min
    when 'percent_off'
      # 满件折：打折（discount_value 是折扣率，如 8.5 表示 85 折）
      # 折扣金额 = 总金额 * (1 - 折扣率/10)
      (total_amount * (1 - discount_value / 10)).round(2)
    else
      0
    end
  end

  # 获取折扣描述文本
  def discount_description
    return nil unless discount_type.present? && discount_threshold.present? && discount_value.present?

    case discount_type
    when 'amount_off'
      "满#{discount_threshold.to_i}减#{discount_value.to_i}"
    when 'percent_off'
      "满#{discount_threshold.to_i}件#{discount_value}折"
    else
      nil
    end
  end

  # 生成折扣快照（用于订单保存）
  def discount_snapshot
    return nil unless discount_active?

    {
      venue_no: venue_no,
      venue_name: name,
      discount_type: discount_type,
      discount_type_name: discount_type_name,
      discount_threshold: discount_threshold.to_f,
      discount_value: discount_value.to_f,
      discount_description: discount_description
    }
  end

  private

  # 生成唯一的 venue_no（使用 BSON ObjectId 格式）
  def generate_venue_no
    self.venue_no ||= BSON::ObjectId.new.to_s
  end
end
