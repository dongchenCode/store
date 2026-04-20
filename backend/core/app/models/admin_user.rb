# frozen_string_literal: true

class AdminUser < ApplicationRecord
  # Include default devise modules.
  devise :database_authenticatable,
         :recoverable, :rememberable, :validatable, :trackable
  include DeviseTokenAuth::Concerns::User

  # 状态常量
  enum :status, { inactive: 0, active: 1 }, default: :active

  # 验证
  validates :name, presence: true
  validates :email, presence: true, uniqueness: { case_sensitive: false }

  # 作用域
  scope :active, -> { where(status: :active) }

  # 回调
  before_validation :set_default_values, on: :create

  private

  def set_default_values
    self.uid = email if uid.blank? && email.present?
    self.provider = 'email' if provider.blank?
  end
end
