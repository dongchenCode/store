# frozen_string_literal: true

# 订单创建服务
# 从购物车读取商品，按商品维度计算优惠
# 优惠计算顺序：商品促销 → 会场折扣（按商品各自会场） → 优惠券折扣（按金额比例分摊）
#
# 锁价节点：
# - 加购时不锁定会场折扣
# - 下单提交时重新校验商品所属会场有效性
# - 会场失效则该商品不享受会场折扣
class OrderCreationService
  attr_reader :user, :merchant, :cart_item_ids, :address, :user_coupon_id, :remark, :errors

  def initialize(user:, merchant:, cart_item_ids:, address:, user_coupon_id: nil, remark: nil, **_options)
    @user = user
    @merchant = merchant
    @cart_item_ids = cart_item_ids
    @address = address
    @user_coupon_id = user_coupon_id
    @remark = remark
    @errors = []
  end

  # 创建订单
  # @return [Order, nil] 成功返回订单，失败返回 nil
  def create
    validate_params!
    return nil if errors.any?

    ActiveRecord::Base.transaction do
      load_cart_items!
      load_and_validate_venues!
      load_user_coupon
      build_order
      build_order_items
      apply_venue_discounts
      apply_coupon_discount
      calculate_totals
      save_order!
      use_coupon!
      clear_cart_items!
      create_commissions
    end

    # 事务提交后再入队，避免事务回滚导致任务空跑
    AutoCancelOrderJob.perform_in(15.minutes, @order.id)

    @order
  rescue RuntimeError => e
    errors << e.message
    Rails.logger.error("OrderCreationService error: #{e.message}\n#{e.backtrace.first(10).join("\n")}")
    nil
  end

  private

  # 验证参数
  def validate_params!
    errors << '请选择商品' if cart_item_ids.blank?
    errors << '请选择收货地址' if address.blank?
  end

  # 加载购物车商品
  def load_cart_items!
    @cart_items = CartItem.by_user(user.user_no)
                          .by_merchant(merchant.code)
                          .where(id: cart_item_ids)

    if @cart_items.empty?
      raise '购物车中没有找到商品'
    end

    # 验证商品和库存
    @cart_items.each do |cart_item|
      product = cart_item.product
      raise "商品 #{product&.name || cart_item.product_id} 不存在或已下架" unless cart_item.valid_product?
      raise "商品 #{product.name} 规格不存在或库存不足" unless cart_item.valid_sku?

      sku = cart_item.sku
      if cart_item.quantity > (sku['stock'] || 0)
        raise "商品 #{product.name} 库存不足"
      end

      # 验证物流规则：检查是否可以发货到该省份
      validate_shipping_to_province!(product)
    end
  end

  # 加载并校验每个商品的会场有效性（锁价节点）
  # 下单时重新校验，会场失效则该商品不享受会场折扣
  def load_and_validate_venues!
    @venue_cache = {}  # venue_no => Venue or nil

    # 收集所有不同的 venue_no
    venue_nos = @cart_items.map(&:venue_no).compact.uniq

    # 批量加载有效会场
    active_venues = merchant.venues.active.where(venue_no: venue_nos)
    active_venues.each do |venue|
      @venue_cache[venue.venue_no] = venue
    end

    # 标记无效会场（已过期或已停用）
    venue_nos.each do |venue_no|
      unless @venue_cache.key?(venue_no)
        @venue_cache[venue_no] = nil  # 标记为无效
        Rails.logger.info("会场 #{venue_no} 已失效，商品将不享受会场折扣")
      end
    end
  end

  # 获取购物车商品的有效会场（可能为 nil）
  def get_valid_venue_for_cart_item(cart_item)
    return nil if cart_item.venue_no.blank?
    @venue_cache[cart_item.venue_no]
  end

  # 加载用户优惠券
  def load_user_coupon
    @user_coupon = nil
    return if user_coupon_id.blank?

    @user_coupon = user.user_coupons.find_by(id: user_coupon_id)
    raise '优惠券不可用' unless @user_coupon&.available?
  end

  # 构建订单
  def build_order
    @order = Order.new(
      user: user,
      merchant: merchant,
      status: :pending_payment,
      shipping_address: address.to_snapshot,
      remark: remark
      # 注：不再设置单一 venue_no，因为不同商品可能来自不同会场
    )

    # 提前生成 order_no，以便 order_items 可以关联
    @order.generate_order_no!

    # 保存用户的分销路径快照
    if user.distributor_path.present?
      @order.distributor_path = user.distributor_path
    end
  end

  # 构建订单商品（计算商品促销优惠）
  def build_order_items
    @order_item_builders = []

    @cart_items.each do |cart_item|
      product = cart_item.product
      sku = cart_item.sku
      sku_id = cart_item.sku_id
      quantity = cart_item.quantity

      # 原价（SKU正常售价）
      sku_original_price = sku['price'].to_f
      # 有效价格（考虑促销）
      effective_price = product.sku_effective_price(sku)
      # 是否在促销中
      on_promotion = product.sku_on_promotion?(sku)

      # 单件促销优惠 = 原价 - 促销价
      promotion_discount_per_unit = on_promotion ? (sku_original_price - effective_price).round(2) : 0

      # 商品总原价（不含促销）
      original_total = (sku_original_price * quantity).round(2)
      # 促销后商品金额
      unit_price = effective_price
      total_price = (unit_price * quantity).round(2)
      # 商品促销总优惠
      promotion_discount = (promotion_discount_per_unit * quantity).round(2)

      # 获取该商品的有效会场（下单时重新校验）
      valid_venue = get_valid_venue_for_cart_item(cart_item)
      item_venue_no = valid_venue&.venue_no  # 只有有效会场才记录

      order_item = @order.order_items.build(
        product_id: product.id.to_s,
        product_snapshot: product.to_snapshot(sku_id: sku_id),
        quantity: quantity,
        unit_price: unit_price,
        total_price: total_price,
        # 新增字段
        venue_no: item_venue_no,               # 记录有效的会场编号
        original_price: original_total,        # 商品原价（不含促销）
        promotion_discount: promotion_discount, # 促销优惠
        venue_discount: 0,                      # 会场折扣（后续计算）
        coupon_discount: 0,                     # 优惠券折扣（后续计算）
        final_price: total_price                # 最终价格（后续更新）
      )

      # 保存用于后续计算的中间数据
      @order_item_builders << {
        order_item: order_item,
        cart_item: cart_item,
        product: product,
        sku: sku,
        sku_id: sku_id,
        valid_venue: valid_venue  # 保存有效会场引用
      }
    end
  end

  # 应用会场折扣（按会场分组计算，再分摊到各商品）
  # 例：会场B有"满2件减5元"，商品2和商品3都属于会场B
  #     先汇总会场B：总金额200，总数量2件 → 触发满减，折扣5元
  #     再按金额比例分摊：商品2减2.5，商品3减2.5
  def apply_venue_discounts
    total_venue_discount = 0

    # 1. 按会场分组商品
    venue_groups = @order_item_builders.group_by { |builder| builder[:valid_venue]&.venue_no }

    venue_groups.each do |venue_no, builders|
      # 跳过无会场的商品
      next if venue_no.nil?

      valid_venue = builders.first[:valid_venue]
      next unless valid_venue.present? && valid_venue.discount_active?

      # 2. 汇总该会场所有商品的金额和数量
      venue_total_amount = builders.sum { |b| b[:order_item].total_price }
      venue_total_quantity = builders.sum { |b| b[:order_item].quantity }

      # 3. 按会场维度计算折扣
      venue_discount = valid_venue.calculate_discount(
        total_amount: venue_total_amount,
        total_quantity: venue_total_quantity
      )

      next if venue_discount <= 0

      # 获取会场快照
      venue_snapshot = valid_venue.discount_snapshot

      # 4. 将会场折扣按金额比例分摊到该会场的各商品
      distributed = 0
      builders.each_with_index do |builder, index|
        order_item = builder[:order_item]

        if index == builders.length - 1
          # 最后一个商品获得剩余折扣，避免舍入误差
          item_discount = (venue_discount - distributed).round(2)
        else
          # 按金额比例计算
          item_discount = (venue_discount * order_item.total_price / venue_total_amount).round(2)
          distributed += item_discount
        end

        order_item.venue_discount = item_discount
        order_item.venue_discount_snapshot = venue_snapshot  # 每个商品记录会场快照
        order_item.final_price = (order_item.total_price - order_item.venue_discount).round(2)
        order_item.final_price = 0 if order_item.final_price < 0
      end

      total_venue_discount += venue_discount
    end

    # 更新订单级别的会场折扣总额
    if total_venue_discount > 0
      @order.venue_discount_amount = total_venue_discount
    end
  end

  # 应用优惠券折扣（按会场折扣后的金额比例分摊）
  # 例：A会场后90、B会场后80，合计170；满减20按90:80分摊
  #     A减10.59、B减9.41；最终A实付79.41、B实付70.59
  def apply_coupon_discount
    return unless @user_coupon.present?

    # 检查优惠券是否适用于订单
    unless @user_coupon.applicable_to_order?(@order, @order.order_items)
      raise '优惠券不适用于当前订单'
    end

    # 计算会场折扣后的商品总金额（用于分摊比例）
    amount_after_venue_discount = @order.order_items.sum do |item|
      item.total_price - item.venue_discount
    end

    coupon_discount_amount = 0

    # 运费券特殊处理：直接抵扣运费，不分摊到商品
    if @user_coupon.coupon_snapshot['coupon_type'] == 'shipping_free'
      shipping_fee = calculate_shipping_fee(@order.order_items.sum(&:total_price))
      coupon_value = @user_coupon.coupon_snapshot['discount_amount'].to_f
      coupon_discount_amount = [coupon_value, shipping_fee].min
      # 运费券不分摊到商品，只记录在订单级别
    else
      # 普通优惠券：按会场折扣后金额计算是否满足使用条件，按此金额计算折扣
      coupon_discount_amount = @user_coupon.calculate_discount(amount_after_venue_discount)

      # 按会场折扣后金额比例分摊到每个商品
      distribute_coupon_discount_to_items(coupon_discount_amount, amount_after_venue_discount)
    end

    # 更新订单级别的优惠券信息
    @order.user_coupon = @user_coupon
    @order.discount_amount = coupon_discount_amount
    @order.coupon_snapshot = @user_coupon.coupon_snapshot
  end

  # 将优惠券折扣按会场折扣后金额比例分摊到每个商品
  # 例：A会场后90、B会场后80，合计170；满减20按90:80分摊
  #     A减 20 * 90/170 = 10.59，B减 20 * 80/170 = 9.41
  # @param total_discount [Float] 优惠券总折扣金额
  # @param base_amount [Float] 会场折扣后的商品总金额
  def distribute_coupon_discount_to_items(total_discount, base_amount)
    return if base_amount <= 0 || total_discount <= 0

    distributed = 0
    items = @order.order_items.to_a

    items.each_with_index do |item, index|
      # 该商品会场折扣后的金额
      item_base = item.total_price - item.venue_discount

      if index == items.length - 1
        # 最后一个商品获得剩余折扣，避免舍入误差
        item_discount = (total_discount - distributed).round(2)
      else
        # 按比例计算折扣
        item_discount = (total_discount * item_base / base_amount).round(2)
        distributed += item_discount
      end

      item.coupon_discount = item_discount

      # 更新最终价格
      item.final_price = (item.total_price - item.venue_discount - item.coupon_discount).round(2)
      item.final_price = 0 if item.final_price < 0
    end
  end

  # 计算订单总金额
  def calculate_totals
    # 商品金额（促销后）
    product_amount = @order.order_items.sum(&:total_price)
    @order.product_amount = product_amount

    # 运费
    @order.shipping_fee = calculate_shipping_fee(product_amount)

    # 会场折扣（已在 apply_venue_discounts 中设置）
    venue_discount = @order.venue_discount_amount || 0

    # 优惠券折扣（已在 apply_coupon_discount 中设置）
    coupon_discount = @order.discount_amount || 0

    # 总金额 = 商品金额 + 运费 - 会场折扣 - 优惠券折扣
    @order.total_amount = [product_amount + @order.shipping_fee - venue_discount - coupon_discount, 0].max
  end

  # 保存订单并扣减库存
  def save_order!
    @order.save!

    # 扣减库存
    @order_item_builders.each do |builder|
      product = builder[:product]
      sku_id = builder[:sku_id]
      quantity = builder[:order_item].quantity

      product.skus.each do |s|
        if s['id'] == sku_id
          s['stock'] = s['stock'].to_i - quantity
        end
      end
      product.save!
    end
  end

  # 使用优惠券
  def use_coupon!
    return unless @user_coupon.present?
    @user_coupon.use!(@order)
  end

  # 清空购物车中已下单的商品
  def clear_cart_items!
    @cart_items.destroy_all
  end

  # 验证商品是否可以发货到收货地址的省份
  # @param product [Product] 商品
  # @raise [RuntimeError] 如果该商品不能发货到收货省份
  def validate_shipping_to_province!(product)
    shipping_rule = product.shipping_rule || {}
    return unless shipping_rule['enabled']

    province = address.province
    return if province.blank?

    restricted_provinces = shipping_rule['restricted_provinces'] || []
    normalized_province = normalize_province(province)
    if restricted_provinces.any? { |p| normalize_province(p) == normalized_province }
      raise "商品 #{product.name} 不支持发货到 #{province}"
    end
  end

  # 标准化省份名称（去除"省"、"市"、"自治区"等后缀）
  # 例如："四川省" -> "四川"，"内蒙古自治区" -> "内蒙古"
  def normalize_province(province)
    return '' if province.blank?
    province.gsub(/省|市|自治区|特别行政区|壮族|回族|维吾尔/, '')
  end

  # 创建分销佣金
  def create_commissions
    return unless @order.distributor_path.present?
    DistributionCommissionService.new(@order).calculate_and_create_commissions
  end

  # 计算运费
  # 运费计算逻辑：
  # 1. 获取收货地址的省份
  # 2. 遍历所有商品的物流规则，计算每个商品的运费
  # 3. 累加所有商品的运费（不同商品可能来自不同供应商）
  #
  # 单个商品运费规则优先级：
  # 1. 如果物流规则未启用，运费为 0（包邮）
  # 2. 如果省份在 non_free_shipping 中，使用该省份的特定运费
  # 3. 否则，检查包邮门槛：
  #    - 如果设置了 free_shipping_threshold 且订单商品金额达到门槛，运费为 0
  #    - 否则使用 default_shipping_fee（未设置则为 0）
  #
  # 按件计费：如果设置了 items_per_fee，运费 = ceil(数量 / items_per_fee) * 单次运费
  def calculate_shipping_fee(product_amount)
    province = @order.shipping_address&.dig('province')
    return 0 if province.blank?

    normalized_province = normalize_province(province)
    total_shipping_fee = 0

    @order_item_builders.each do |builder|
      product = builder[:product]
      quantity = builder[:order_item].quantity
      shipping_rule = product.shipping_rule || {}

      # 物流规则未启用，该商品包邮
      next unless shipping_rule['enabled']

      # 检查是否有该省份的特定运费（标准化省份名称后匹配）
      non_free_shipping = shipping_rule['non_free_shipping'] || {}
      matched_fee = non_free_shipping.find { |p, _| normalize_province(p) == normalized_province }&.last
      if matched_fee
        total_shipping_fee += apply_items_per_fee(matched_fee.to_f, quantity, shipping_rule)
        next
      end

      # 检查包邮门槛
      threshold = shipping_rule['free_shipping_threshold']
      default_fee = shipping_rule['default_shipping_fee'].to_f

      if threshold.present? && threshold > 0
        # 有包邮门槛，检查是否满足
        if product_amount < threshold
          total_shipping_fee += apply_items_per_fee(default_fee, quantity, shipping_rule)
        end
        # 满足门槛则包邮，不增加运费
      elsif default_fee > 0
        # 没有门槛但有默认运费
        total_shipping_fee += apply_items_per_fee(default_fee, quantity, shipping_rule)
      end
      # 没有门槛也没有默认运费，该商品包邮
    end

    total_shipping_fee.round(2)
  end

  # 按件计费：items_per_fee 表示每份运费包含的件数
  # 例：运费 10 元，items_per_fee = 2，购买 5 件 → ceil(5/2) * 10 = 30 元
  def apply_items_per_fee(base_fee, quantity, shipping_rule)
    items_per_fee = shipping_rule['items_per_fee'].to_i
    return base_fee if items_per_fee <= 0

    ((quantity.to_f / items_per_fee).ceil * base_fee).round(2)
  end
end
