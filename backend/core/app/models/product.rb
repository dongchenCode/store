# frozen_string_literal: true

class Product
  include Mongoid::Document
  include Mongoid::Timestamps

  # 基本字段
  field :merchant_id, type: Integer
  field :name, type: String
  field :title, type: String
  field :description, type: String
  field :category_path, type: String  # 多级分类字符串，例如：数码/手机配件/保护壳
  field :status, type: String, default: 'draft'  # draft, pending_review, active, inactive, banned
  field :reject_reason, type: String  # 审核拒绝原因
  field :tags, type: Array, default: []
  field :images, type: Array, default: []
  field :sales_count, type: Integer, default: 0
  field :sort_order, type: Integer, default: 0

  # 规格相关字段（商品必须有规格）
  field :spec_options, type: Array, default: []
  # 结构: [{ name: "颜色", values: ["红色", "蓝色"] }, { name: "尺码", values: ["S", "M", "L"] }]
  field :skus, type: Array, default: []
  # 结构: [{ id: "sku_001", specs: { "颜色": "红色", "尺码": "S" }, price: 99.0, original_price: 129.0, stock: 100, image: nil,
  #          promotion_price: 79.0, promotion_start: "2024-01-01T00:00:00", promotion_end: "2024-01-31T23:59:59",
  #          is_default: true }]  # is_default: 购物时默认选中的 SKU
  # 促销价格优先级：如果在促销时间范围内且有 promotion_price，则使用 promotion_price

  # 自定义字段（来自商户定义的额外属性）
  field :custom_field_values, type: Hash, default: {}
  # 结构: { "字段名" => "值", "产地" => "日本", ... }

  # 物流规则
  field :shipping_rule, type: Hash, default: {}
  # 结构: {
  #   enabled: false,                        # 是否启用物流规则（不启用表示全国包邮）
  #   free_shipping_threshold: 99.0,         # 包邮门槛（满多少元包邮，nil 表示无门槛）
  #   default_shipping_fee: 10.0,            # 默认运费（未达到包邮门槛时收取，nil 或 0 表示包邮）
  #   items_per_fee: nil,                    # 每份运费包含的件数（nil 表示不按件计费，如 2 表示每 2 件收一次运费）
  #   restricted_provinces: [],              # 不发货的省份列表
  #   non_free_shipping: {                   # 特定省份运费（优先级高于默认运费）
  #     "北京" => 10.0,
  #     "上海" => 15.0
  #   },
  #   remark: ""                             # 物流规则备注
  # }

  # 搜索分词字段（由 jieba 分词服务生成）
  field :search_tokens, type: Array, default: []
  # 结构: ["苹果", "手机", "手机壳", "透明", ...]

  # 索引
  index({ merchant_id: 1 })
  index({ category_path: 1 })
  index({ status: 1 })
  index({ tags: 1 })
  index({ created_at: -1 })
  index({ search_tokens: 1 })  # 分词搜索索引
  index({ name: 'text', title: 'text', description: 'text' })  # 全文索引（备用）

  # 验证
  validates :merchant_id, presence: true
  validates :name, presence: true
  validates :title, presence: true
  validates :status, inclusion: { in: %w[draft pending_review active inactive banned] }
  validate :validate_skus

  # 作用域
  scope :active, -> { where(status: 'active') }
  scope :pending, -> { where(status: 'pending_review') }
  scope :published, -> { where(:status.in => %w[active inactive]) }
  scope :by_merchant, ->(merchant_id) { where(merchant_id: merchant_id) }
  scope :by_category, ->(category_path) { where(category_path: category_path) }
  scope :by_category_prefix, ->(path) { where(category_path: /^#{Regexp.escape(path)}/) }
  scope :with_tag, ->(tag) { where(:tags.in => [tag]) }
  scope :ordered, -> { order(sort_order: :desc, created_at: :desc) }
  scope :newest, -> { order(created_at: :desc) }

  # 回调
  before_save :ensure_category_exists
  before_save :update_search_tokens
  before_save :ensure_sku_ids

  # ========== 价格和库存（从 SKU 计算）==========

  # 最低价格
  def price
    return 0 if skus.blank?

    skus.map { |s| s['price'].to_f }.min
  end

  # 最高原价
  def original_price
    return nil if skus.blank?

    prices = skus.map { |s| s['original_price']&.to_f }.compact
    prices.max
  end

  # 总库存
  def stock
    return 0 if skus.blank?

    skus.sum { |s| s['stock'].to_i }
  end

  # 价格区间
  def price_range
    return { min: 0, max: 0 } if skus.blank?

    prices = skus.map { |s| s['price'].to_f }
    { min: prices.min, max: prices.max }
  end

  # ========== 促销相关方法 ==========

  # 检查 SKU 是否在促销中
  def sku_on_promotion?(sku)
    return false unless sku
    return false if sku['promotion_price'].blank?

    now = Time.current
    start_time = sku['promotion_start'].present? ? Time.parse(sku['promotion_start'].to_s) : nil
    end_time = sku['promotion_end'].present? ? Time.parse(sku['promotion_end'].to_s) : nil

    # 如果没有设置时间限制，只要有促销价就算促销中
    return true if start_time.nil? && end_time.nil?

    (start_time.nil? || now >= start_time) && (end_time.nil? || now <= end_time)
  end

  # 获取 SKU 的有效价格（考虑促销）
  def sku_effective_price(sku)
    return 0 unless sku

    if sku_on_promotion?(sku)
      sku['promotion_price'].to_f
    else
      sku['price'].to_f
    end
  end

  # 获取 SKU 的折扣率（百分比，如：8.5 表示 85 折）
  def sku_discount_rate(sku)
    return nil unless sku_on_promotion?(sku)
    return nil if sku['price'].to_f.zero?

    ((sku['promotion_price'].to_f / sku['price'].to_f) * 10).round(1)
  end

  # 商品是否有任何 SKU 在促销中
  def on_promotion?
    return false if skus.blank?

    skus.any? { |sku| sku_on_promotion?(sku) }
  end

  # 获取最低促销价
  def min_promotion_price
    return nil if skus.blank?

    active_promotion_skus = skus.select { |sku| sku_on_promotion?(sku) }
    return nil if active_promotion_skus.empty?

    active_promotion_skus.map { |s| s['promotion_price'].to_f }.min
  end

  # 获取最高促销价
  def max_promotion_price
    return nil if skus.blank?

    active_promotion_skus = skus.select { |sku| sku_on_promotion?(sku) }
    return nil if active_promotion_skus.empty?

    active_promotion_skus.map { |s| s['promotion_price'].to_f }.max
  end

  # 获取促销价区间
  def promotion_price_range
    return nil if skus.blank?

    active_promotion_skus = skus.select { |sku| sku_on_promotion?(sku) }
    return nil if active_promotion_skus.empty?

    prices = active_promotion_skus.map { |s| s['promotion_price'].to_f }
    { min: prices.min, max: prices.max }
  end

  # 获取最低有效价格（原价或促销价）
  def min_effective_price
    return 0 if skus.blank?

    skus.map { |sku| sku_effective_price(sku) }.min
  end

  # 获取促销标签（返回第一个促销中 SKU 的标签）
  def promotion_tag
    return nil if skus.blank?

    active_sku = skus.find { |sku| sku_on_promotion?(sku) && sku['promotion_tag'].present? }
    active_sku&.dig('promotion_tag')
  end

  # ========== 状态检查 ==========

  def draft?
    status == 'draft'
  end

  def pending_review?
    status == 'pending_review'
  end

  def active?
    status == 'active'
  end

  def inactive?
    status == 'inactive'
  end

  def banned?
    status == 'banned'
  end

  def published?
    %w[active inactive].include?(status)
  end

  # 获取状态的翻译文本
  def human_status
    I18n.t("enums.product.status.#{status}", default: status)
  end

  # 获取商户
  def merchant
    @merchant ||= Merchant.find_by(id: merchant_id)
  end

  # 获取分销规则（从 PostgreSQL）
  def distribution_rule
    @distribution_rule ||= DistributionRule.find_by(target_type: 'Product', target_id: id.to_s)
  end

  # 获取分类
  def category
    @category ||= Category.find_by(path: category_path) if category_path.present?
  end

  # 获取所有分类层级
  def category_hierarchy
    return [] if category_path.blank?

    paths = []
    current = ''
    category_path.split('/').each do |part|
      current = current.empty? ? part : "#{current}/#{part}"
      paths << current
    end

    Category.where(:path.in => paths).ordered.to_a
  end

  # 提审
  def submit_review!
    update!(status: 'pending_review', reject_reason: nil)
  end

  # 撤回审核
  def withdraw_review!
    update!(status: 'draft', reject_reason: nil)
  end

  # 上架（管理员操作）
  def publish!
    update!(status: 'active', reject_reason: nil)
  end

  # 下架
  def unpublish!
    update!(status: 'inactive')
  end

  # 封禁
  def ban!
    update!(status: 'banned')
  end

  # 解禁
  def unban!
    update!(status: 'inactive')
  end

  # ========== SKU 操作 ==========

  # 根据 SKU ID 查找
  def find_sku(sku_id)
    return nil if skus.blank?

    skus.find { |s| s['id'] == sku_id }
  end

  # 获取默认 SKU（优先 is_default=true 的，否则返回第一个有库存的，最后返回第一个）
  def default_sku
    return nil if skus.blank?

    # 1. 优先返回标记为默认的 SKU
    default = skus.find { |s| s['is_default'] == true }
    return default if default

    # 2. 否则返回第一个有库存的 SKU
    in_stock = skus.find { |s| (s['stock'] || 0) > 0 }
    return in_stock if in_stock

    # 3. 都没有就返回第一个
    skus.first
  end

  # 获取默认 SKU ID
  def default_sku_id
    default_sku&.dig('id')
  end

  # 根据规格组合查找 SKU
  def find_sku_by_specs(spec_values)
    return nil if skus.blank?

    skus.find do |sku|
      sku_specs = sku['specs'] || {}
      spec_values.all? { |k, v| sku_specs[k.to_s] == v || sku_specs[k.to_sym] == v }
    end
  end

  # 检查 SKU 库存
  def sku_in_stock?(sku_id, quantity = 1)
    sku = find_sku(sku_id)
    return false unless sku

    (sku['stock'] || 0) >= quantity
  end

  # 扣减 SKU 库存
  def deduct_sku_stock!(sku_id, quantity)
    sku = find_sku(sku_id)
    raise 'SKU not found' unless sku
    raise 'Insufficient stock' if (sku['stock'] || 0) < quantity

    sku['stock'] = (sku['stock'] || 0) - quantity
    save!
  end

  # 增加 SKU 库存（退货时）
  def restore_sku_stock!(sku_id, quantity)
    sku = find_sku(sku_id)
    raise 'SKU not found' unless sku

    sku['stock'] = (sku['stock'] || 0) + quantity
    save!
  end

  # 增加销量
  def increment_sales!(quantity = 1)
    inc(sales_count: quantity)
  end

  # ========== 快照（用于订单）==========

  def to_snapshot(sku_id:)
    sku = find_sku(sku_id)
    raise 'SKU not found' unless sku

    on_promotion = sku_on_promotion?(sku)
    effective_price = sku_effective_price(sku)

    {
      id: id.to_s,
      name: name,
      title: title,
      category_path: category_path,
      images: images,
      merchant_id: merchant_id,
      merchant_name: merchant&.name,
      spec_options: spec_options,
      sku_id: sku['id'],
      sku_specs: sku['specs'],
      price: sku['price'].to_f,
      original_price: sku['original_price']&.to_f,
      sku_image: sku['image'],
      custom_field_values: custom_field_values || {},
      # 促销信息
      on_promotion: on_promotion,
      promotion_price: on_promotion ? sku['promotion_price'].to_f : nil,
      promotion_tag: on_promotion ? sku['promotion_tag'] : nil,
      effective_price: effective_price,
      discount_rate: on_promotion ? sku_discount_rate(sku) : nil,
      # 物流规则快照
      shipping_rule: shipping_rule || {}
    }
  end

  def ensure_category_exists
    return if category_path.blank?

    Category.find_or_create_by_path(category_path)
  end

  # 更新搜索分词
  def update_search_tokens(force: false)
    # 只在相关字段变化时重新分词
    return unless force || name_changed? || title_changed?

    search_text = [name, title].compact.join(' ')

    # 1. 外部分词服务的结果
    tokens = TokenizerService.tokenize(search_text)

    # 2. 对分词结果逐字拆分（支持单字搜索）
    chars = tokens.flat_map(&:chars)

    # 合并去重
    self.search_tokens = (tokens + chars).uniq
  end

  def validate_skus
    return if skus.blank?

    skus.each_with_index do |sku, index|
      errors.add(:skus, "第#{index + 1}个SKU缺少价格") if sku['price'].blank?
      errors.add(:skus, "第#{index + 1}个SKU价格必须大于0") if sku['price'].to_f <= 0
      errors.add(:skus, "第#{index + 1}个SKU缺少规格") if sku['specs'].blank?
    end
  end

  # 确保每个 SKU 都有唯一 ID（由后端生成）
  def ensure_sku_ids
    return if skus.blank?

    existing_ids = Set.new
    skus.each do |sku|
      # 如果没有 ID 或 ID 重复，生成新的
      if sku['id'].blank? || existing_ids.include?(sku['id'])
        sku['id'] = generate_sku_id
      end
      existing_ids.add(sku['id'])
    end
  end

  def generate_sku_id
    "sku_#{SecureRandom.hex(8)}"
  end
end
