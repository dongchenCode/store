# 分销佣金计算服务
# 按订单商品维度计算佣金，支持多级分销商向上级逐级分成
# 分佣金额 = 商品促销后金额 - 会场折扣 - 优惠券折扣
class DistributionCommissionService
  attr_reader :order

  def initialize(order)
    @order = order
  end

  # 计算并创建佣金记录（按商品维度）
  def calculate_and_create_commissions
    return [] unless order.user.present?

    # 保存用户的分销路径快照到订单
    save_distributor_path_snapshot!

    # 使用订单的分销路径快照（而不是用户当前的路径）
    path_array = order.distributor_path_array
    return [] if path_array.empty?

    # 获取直接分销商（路径最后一个）
    direct_distributor = User.find_by(user_no: path_array.last)
    return [] if direct_distributor.nil? || !direct_distributor.is_distributor?

    all_commissions = []

    # 按商品维度计算佣金
    order.order_items.each do |order_item|
      commissions = calculate_item_commissions(order_item, path_array)
      all_commissions.concat(commissions)
    end

    # 更新订单总佣金
    total_commission = all_commissions.sum(&:commission_amount)
    order.update(total_commission: total_commission)

    all_commissions
  end

  private

  # 计算单个商品的佣金
  def calculate_item_commissions(order_item, path_array)
    # 获取适用于该商品的分销规则
    rule = find_rule_for_item(order_item)
    return [] unless rule

    # 计算可分佣金额（商品的 final_price，已扣除所有优惠）
    commissionable_amount = order_item.commissionable_amount
    return [] if commissionable_amount <= 0

    # 计算总推广佣金
    total_promotion_amount = rule.calculate_total_commission(amount: commissionable_amount)
    return [] if total_promotion_amount <= 0

    commissions = []

    # 获取分销链上的所有分销商（从订单的分销路径获取，从后往前）
    distributors_chain = get_distributors_chain_from_path(path_array)

    # 计算每级分销商的佣金
    remaining_amount = total_promotion_amount
    parent_share_ratio = DistributionSetting.parent_share_ratio / 100.0

    distributors_chain.each_with_index do |distributor, index|
      level = index + 1

      if index == distributors_chain.length - 1
        # 最顶级的分销商获得剩余全部
        commission_amount = remaining_amount
      else
        # 计算需要分给上级的金额
        share_to_parent = (remaining_amount * parent_share_ratio).round(2)
        commission_amount = remaining_amount - share_to_parent
        remaining_amount = share_to_parent
      end

      next if commission_amount <= 0

      commission = create_commission_record(
        order_item: order_item,
        distributor: distributor,
        level: level,
        rule: rule,
        commission_amount: commission_amount,
        item_amount: commissionable_amount
      )
      commissions << commission if commission
    end

    commissions
  end

  # 保存用户的分销路径快照到订单
  def save_distributor_path_snapshot!
    return if order.distributor_path.present?  # 已保存则跳过

    user_path = order.user.distributor_path
    order.update_column(:distributor_path, user_path) if user_path.present?
  end

  # 从分销路径获取分销商链（从直接分销商到最上级）
  def get_distributors_chain_from_path(path_array)
    max_level = DistributionSetting.max_distributor_level
    chain = []

    # 从路径末尾往前取（直接分销商在最后）
    path_array.reverse.each do |user_no|
      break if chain.length >= max_level

      distributor = User.find_by(user_no: user_no)
      next unless distributor&.is_distributor?

      chain << distributor
    end

    chain
  end

  # 创建佣金记录（商品维度）
  def create_commission_record(order_item:, distributor:, level:, rule:, commission_amount:, item_amount:)
    CommissionRecord.create!(
      order_no: order.order_no,
      order_item_no: order_item.order_item_no,
      distributor: distributor,
      level: level,
      rule_type: rule.target_type,
      commission_amount: commission_amount,
      item_amount: item_amount,
      status: 'pending',
      snapshot: build_snapshot(rule, order_item)
    )
  rescue => e
    Rails.logger.error("Failed to create commission record: #{e.message}")
    nil
  end

  # 构建佣金快照（包含规则和商品信息）
  def build_snapshot(rule, order_item)
    {
      # 规则信息
      rule_id: rule.target_id,
      commission_type: rule.commission_type,
      commission_value: rule.commission_value,
      rule_snapshot: rule.snapshot,
      # 商品信息
      product_id: order_item.product_id,
      product_name: order_item.product_name,
      quantity: order_item.quantity,
      original_price: order_item.original_price,
      promotion_discount: order_item.promotion_discount,
      venue_discount: order_item.venue_discount,
      coupon_discount: order_item.coupon_discount,
      final_price: order_item.final_price
    }
  end

  # 查找适用于商品的分销规则
  def find_rule_for_item(order_item)
    # 获取商品规则
    product_rule = find_product_rule(order_item.product_id)
    # 获取会场规则
    venue_rule = find_venue_rule(order_item.venue_no)

    # 从会场获取优先级设置，如果会场没有设置则使用商品优先
    priority = venue_rule_priority(order_item.venue_no) || 'product'

    # 根据优先级返回规则
    case priority
    when 'product'
      product_rule || venue_rule
    when 'venue'
      venue_rule || product_rule
    else
      product_rule || venue_rule
    end
  end

  # 获取商品的分销规则
  def find_product_rule(product_id)
    return nil if product_id.blank?
    DistributionRule.active.for_product([product_id]).first
  end

  # 获取会场的分销规则
  def find_venue_rule(venue_no)
    return nil if venue_no.blank?

    venue = Venue.find_by(venue_no: venue_no)
    return nil unless venue

    DistributionRule.active.for_venue(venue.id).first
  end

  # 获取会场的规则优先级设置
  def venue_rule_priority(venue_no)
    return nil if venue_no.blank?

    venue = Venue.find_by(venue_no: venue_no)
    venue&.distribution_rule_priority
  end
end
