# frozen_string_literal: true

class CartItem < ApplicationRecord
  # 关联
  belongs_to :user, primary_key: :user_no, foreign_key: :user_no, optional: true

  # 验证
  validates :user_no, presence: true
  validates :product_id, presence: true
  validates :sku_id, presence: true
  validates :quantity, presence: true, numericality: { greater_than: 0 }
  validates :merchant_code, presence: true
  validates :source, inclusion: { in: %w[cart buy_now] }
  validates :product_id, uniqueness: { scope: [:user_no, :sku_id, :source], message: "该商品已在购物车中" }

  # 作用域
  scope :by_user, ->(user_no) { where(user_no: user_no) }
  scope :by_merchant, ->(merchant_code) { where(merchant_code: merchant_code) }
  scope :cart, -> { where(source: 'cart') }
  scope :buy_now, -> { where(source: 'buy_now') }

  # 获取商品（从 MongoDB）
  def product
    @product ||= Product.find(product_id) rescue nil
  end

  # 获取 SKU 信息
  def sku
    product&.find_sku(sku_id)
  end

  # 商品是否有效（存在且上架）
  def valid_product?
    product&.active?
  end

  # SKU 是否有效（存在且有库存）
  def valid_sku?
    sku.present? && (sku['stock'] || 0) > 0
  end

  # 获取有效价格（考虑促销）
  def effective_price
    return 0 unless sku
    product.sku_effective_price(sku)
  end

  # 是否在促销中
  def on_promotion?
    return false unless sku
    product.sku_on_promotion?(sku)
  end
end
