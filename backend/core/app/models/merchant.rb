# frozen_string_literal: true

class Merchant < ApplicationRecord
  include EnumTranslatable

  # 状态常量
  enum :status, { inactive: 0, active: 1 }, default: :active

  # 枚举翻译
  translates_enum :status

  # 关联
  has_many :merchant_user_merchants, dependent: :destroy
  has_many :merchant_users, through: :merchant_user_merchants
  has_many :orders, dependent: :restrict_with_error
  has_many :merchant_customers, dependent: :destroy
  has_many :customers, through: :merchant_customers, source: :user
  has_many :venues, dependent: :destroy
  has_many :coupons, dependent: :destroy
  has_many :customer_service_links, dependent: :destroy
  has_many :banners, dependent: :destroy

  # 验证
  validates :name, presence: true
  validates :code, presence: true, uniqueness: { case_sensitive: false }

  # 作用域
  scope :active, -> { where(status: :active) }

  # 回调
  before_validation :generate_code, on: :create

  # 实例方法
  def active?
    status == 'active'
  end

  # 生成或重新生成密钥
  def generate_secret_key!
    update!(secret_key: SecureRandom.hex(32))
  end

  # 是否已配置嵌入功能（需要同时配置 secret_key 和 h5_base_url）
  def embed_enabled?
    secret_key.present? && h5_base_url.present?
  end

  private

  def generate_code
    return if code.present?

    loop do
      self.code = SecureRandom.alphanumeric(8).upcase
      break unless Merchant.exists?(code: code)
    end
  end
end
