class Address < ApplicationRecord
  belongs_to :user, primary_key: :user_no, foreign_key: :user_no

  # Validations
  validates :name, :phone, :province, :city, :district, :address, presence: true
  validates :phone, format: { with: /\A1[3-9]\d{9}\z/, message: '格式不正确' }

  # Scopes
  scope :default_first, -> { order(is_default: :desc, created_at: :desc) }

  # Callbacks
  before_save :ensure_single_default

  # 返回完整地址
  def full_address
    "#{province}#{city}#{district}#{address}"
  end

  # 转换为快照数据
  def to_snapshot
    {
      name: name,
      phone: phone,
      province: province,
      city: city,
      district: district,
      address: address,
      postal_code: postal_code,
      full_address: full_address
    }
  end

  private

  def ensure_single_default
    return unless is_default? && is_default_changed?

    user.addresses.where(is_default: true).where.not(id: id).update_all(is_default: false)
  end
end
