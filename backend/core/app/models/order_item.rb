class OrderItem < ApplicationRecord
  # 通过 order_no 关联 Order（非外键关联）
  # optional: true 因为在嵌套创建时，Order 还未保存，无法通过 order_no 查找
  belongs_to :order, primary_key: :order_no, foreign_key: :order_no, optional: true

  # 佣金记录关联
  has_many :commission_records, primary_key: :order_item_no, foreign_key: :order_item_no

  # Validations
  validates :order_no, :product_id, :quantity, :unit_price, :total_price, presence: true
  validates :order_item_no, presence: true, uniqueness: true
  validates :quantity, numericality: { greater_than: 0 }

  # Callbacks
  before_validation :generate_order_item_no, on: :create

  # 生成订单商品编号
  # 格式：OI + 月日年 + 随机4位 + 当日秒数 = OI012126ABCD12345XYZ
  def generate_order_item_no
    return if order_item_no.present?
    self.order_item_no = SerialNo.generate('OI')
  end

  # 计算可分佣金额（扣除所有优惠后的实付金额）
  def commissionable_amount
    final_price || total_price
  end

  # 获取商品名称（从快照）
  def product_name
    product_snapshot&.dig('name') || product_snapshot&.dig(:name)
  end

  # 获取商品主图（从快照，优先使用SKU图片）
  def product_image
    # 优先使用 SKU 图片
    sku_image = product_snapshot&.dig('sku_image') || product_snapshot&.dig(:sku_image)
    return sku_image if sku_image.present?

    # 回退到商品主图
    images = product_snapshot&.dig('images') || product_snapshot&.dig(:images)
    images&.first
  end

  # 获取SKU ID（从快照）
  def sku_id
    product_snapshot&.dig('sku_id') || product_snapshot&.dig(:sku_id)
  end

  # 获取SKU规格（从快照）
  def sku_specs
    product_snapshot&.dig('sku_specs') || product_snapshot&.dig(:sku_specs) || {}
  end

  # 是否有促销（从快照）
  def on_promotion?
    product_snapshot&.dig('on_promotion') || product_snapshot&.dig(:on_promotion) || false
  end

  # 促销价（从快照）
  def promotion_price
    product_snapshot&.dig('promotion_price') || product_snapshot&.dig(:promotion_price)
  end

  # SKU 单价原价（从快照，用于显示划线价）
  def sku_original_price
    product_snapshot&.dig('price') || product_snapshot&.dig(:price)
  end

  # 折扣率（从快照）
  def discount_rate
    product_snapshot&.dig('discount_rate') || product_snapshot&.dig(:discount_rate)
  end

  # 促销标签（从快照）
  def promotion_tag
    product_snapshot&.dig('promotion_tag') || product_snapshot&.dig(:promotion_tag)
  end
end
