class Order < ApplicationRecord
  include EnumTranslatable

  belongs_to :user, primary_key: :user_no, foreign_key: :user_no
  belongs_to :merchant
  belongs_to :admin_user, optional: true
  belongs_to :user_coupon, optional: true

  # 分销关联（通过 order_no）
  has_many :commission_records, primary_key: :order_no, foreign_key: :order_no, dependent: :destroy

  # 订单商品（通过 order_no）
  has_many :order_items, primary_key: :order_no, foreign_key: :order_no, dependent: :destroy

  # 订单包裹（多包裹发货）
  has_many :order_shipments, primary_key: :order_no, foreign_key: :order_no, dependent: :destroy

  # 售后工单
  has_many :after_sale_tickets, dependent: :destroy

  # 交易流水
  has_many :payment_transactions, primary_key: :order_no, foreign_key: :order_no

  # 检查是否有进行中的工单
  def has_active_ticket?
    after_sale_tickets.active.exists?
  end

  # === 分销路径相关方法 ===

  # 获取分销路径数组
  def distributor_path_array
    distributor_path.present? ? distributor_path.split('/') : []
  end

  # 获取直接分销商（路径中最后一个）
  def direct_distributor
    path_array = distributor_path_array
    return nil if path_array.empty?
    User.find_by(user_no: path_array.last)
  end

  # 获取指定层级的分销商（1表示直接上级，2表示上上级...）
  def distributor_at_level(level)
    path_array = distributor_path_array
    return nil if level <= 0 || level > path_array.length
    User.find_by(user_no: path_array[-level])
  end

  # 状态枚举
  enum :status, {
    pending_payment: 0,   # 待支付
    paid: 1,              # 已支付
    shipped: 2,           # 已发货
    received: 5,          # 已收货
    completed: 3,         # 已完成
    cancelled: 4          # 已取消
  }

  # 发货类型枚举（nil 表示未选择）
  enum :shipping_type, {
    physical: 0,   # 实物发货
    virtual: 1     # 虚拟发货
  }, prefix: true

  # 枚举翻译
  translates_enum :status, :shipping_type

  # Validations
  validates :order_no, presence: true, uniqueness: true

  # Callbacks
  before_validation :generate_order_no, on: :create
  after_create :create_merchant_customer_association

  # 发货（添加包裹）
  # @param shipping_company [String] 物流公司编码
  # @param shipping_no [String] 物流单号
  # @param remark [String] 备注（如：包裹1）
  # @return [OrderShipment] 新创建的包裹
  def ship!(shipping_company:, shipping_no:, remark: nil)
    raise '订单状态不正确' unless can_ship?

    shipment = nil
    transaction do
      # 创建包裹记录
      shipment = order_shipments.create!(
        shipping_company: shipping_company,
        shipping_no: shipping_no,
        remark: remark
      )

      # 如果是第一个包裹，更新订单状态
      if paid?
        update!(
          status: :shipped,
          shipped_at: Time.current
        )
      end
    end

    # 异步查询物流信息并订阅推送
    Kuaidi100TrackingJob.perform_async(shipment.id)

    shipment
  end

  # 虚拟发货
  def virtual_ship!
    raise '订单状态不正确' unless can_ship?
    raise '发货类型不正确' unless shipping_type_virtual?

    update!(
      status: :shipped,
      shipped_at: Time.current
    )
  end

  # 确认收货/完成
  def complete!
    raise '订单状态不正确' unless can_complete?

    transaction do
      update!(
        status: :completed,
        completed_at: Time.current
      )
      # 订单完成后结算佣金
      settle_commissions!
    end
  end

  # 商户主动完成订单
  def complete_by_merchant!
    raise '订单状态不正确' unless can_complete_by_merchant?

    transaction do
      update!(
        status: :completed,
        completed_at: Time.current
      )
      # 订单完成后结算佣金
      settle_commissions!
    end
  end

  # 确认收货
  def receive!
    raise '订单状态不正确' unless can_receive?

    update!(
      status: :received,
      received_at: Time.current
    )
  end

  # 取消订单
  def cancel!
    raise '订单状态不正确' unless can_cancel?

    transaction do
      update!(
        status: :cancelled,
        cancelled_at: Time.current
      )
      restore_stock!
      release_coupon!
      cancel_commissions!
    end
  end

  # 结算佣金
  def settle_commissions!
    commission_records.pending.find_each do |record|
      record.settle!
    end
  end

  # 取消佣金
  def cancel_commissions!
    commission_records.pending.find_each do |record|
      record.cancel!
    end
  end

  # 状态判断
  def can_ship?
    paid? || shipped?
  end

  def can_receive?
    shipped?
  end

  def can_complete?
    received?
  end

  # 商户可以完成订单的条件：已收货 或 有已完结的工单
  def can_complete_by_merchant?
    return true if received?
    return true if has_closed_ticket?
    false
  end

  # 检查是否有已完结的工单
  def has_closed_ticket?
    after_sale_tickets.closed.exists?
  end

  def can_cancel?
    pending_payment? || paid?
  end

  # 计算金额
  def calculate_amounts
    self.product_amount = order_items.sum { |item| item.total_price || 0 }
    self.shipping_fee ||= 0
    self.total_amount = product_amount + shipping_fee
  end

  # 是否所有包裹都已签收
  def all_shipments_signed?
    return false if order_shipments.empty?
    order_shipments.all?(&:signed?)
  end

  # 是否有任何包裹异常
  def any_shipment_abnormal?
    order_shipments.abnormal.exists?
  end

  # 获取综合物流状态
  def shipments_status_summary
    return '未发货' if order_shipments.empty?
    return '全部签收' if all_shipments_signed?
    return '部分异常' if any_shipment_abnormal?

    signed_count = order_shipments.signed.count
    total_count = order_shipments.count
    signed_count > 0 ? "已签收 #{signed_count}/#{total_count}" : '运输中'
  end

  private

  def generate_order_no
    # 使用 BSON::ObjectId 生成唯一订单号
    self.order_no ||= BSON::ObjectId.new.to_s
  end

  # 恢复库存（取消订单时）
  def restore_stock!
    order_items.each do |item|
      product = begin
        Product.find(item.product_id)
      rescue StandardError
        nil
      end
      next unless product

      snapshot = item.product_snapshot || {}
      sku_id = snapshot['sku_id'] || snapshot[:sku_id]
      next unless sku_id

      product.skus.each do |s|
        if s['id'] == sku_id
          s['stock'] = s['stock'].to_i + item.quantity
        end
      end
      product.save!
    end
  end

  # 释放优惠券（取消订单时）
  def release_coupon!
    return unless user_coupon.present?

    user_coupon.update!(order_id: nil, used_at: nil)
    user_coupon.coupon&.decrement!(:used_quantity)
  end

  public

  # 公开方法：提前生成 order_no（用于在保存前关联 order_items）
  def generate_order_no!
    generate_order_no
  end

  # 创建订单后自动建立商户与客户的关联
  def create_merchant_customer_association
    MerchantCustomer.create_or_update_from_order!(self)
  end
end
