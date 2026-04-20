# frozen_string_literal: true

class MerchantUser < ApplicationRecord
  # Include default devise modules.
  devise :database_authenticatable,
         :recoverable, :rememberable, :validatable, :trackable
  include DeviseTokenAuth::Concerns::User

  # 状态常量
  enum :status, { inactive: 0, active: 1 }, default: :active

  # 关联
  has_many :merchant_user_merchants, dependent: :destroy
  has_many :merchants, through: :merchant_user_merchants

  # 验证
  validates :name, presence: true
  validates :email, presence: true, uniqueness: { case_sensitive: false }

  # 作用域
  scope :active, -> { where(status: :active) }

  # 回调
  before_validation :set_default_values, on: :create

  # 获取主要商户
  def primary_merchant
    merchant_user_merchants.find_by(is_primary: true)&.merchant
  end

  # 获取有效商户列表
  def active_merchants
    merchants.active
  end

  # 是否有有效商户
  def has_active_merchant?
    active_merchants.exists?
  end

  private

  def set_default_values
    self.uid = email if uid.blank? && email.present?
    self.provider = 'email' if provider.blank?
  end
end
