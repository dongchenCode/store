# frozen_string_literal: true

class MerchantUserMerchant < ApplicationRecord
  # 关联
  belongs_to :merchant_user
  belongs_to :merchant

  # 验证
  validates :merchant_user_id, uniqueness: { scope: :merchant_id }

  # 作用域
  scope :primary, -> { where(is_primary: true) }

  # 回调
  after_save :ensure_single_primary

  private

  # 确保每个用户只有一个主要商户
  def ensure_single_primary
    return unless is_primary?

    MerchantUserMerchant
      .where(merchant_user_id: merchant_user_id, is_primary: true)
      .where.not(id: id)
      .update_all(is_primary: false)
  end
end
