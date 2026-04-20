# frozen_string_literal: true

class User < ApplicationRecord
  # Include default devise modules.
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable, :trackable
  include DeviseTokenAuth::Concerns::User

  # 状态常量
  enum :status, { inactive: 0, active: 1 }, default: :active

  # 关联
  has_many :addresses, primary_key: :user_no, foreign_key: :user_no, dependent: :destroy
  has_many :orders, primary_key: :user_no, foreign_key: :user_no, dependent: :restrict_with_error
  has_many :after_sale_tickets, primary_key: :user_no, foreign_key: :user_no, dependent: :destroy
  has_many :merchant_customers, primary_key: :user_no, foreign_key: :user_no, dependent: :destroy
  has_many :related_merchants, through: :merchant_customers, source: :merchant
  has_many :user_coupons, primary_key: :user_no, foreign_key: :user_no, dependent: :destroy

  # 分销关联 - 通过 distributor_path 解析
  has_many :commission_records, primary_key: :user_no, foreign_key: :distributor_no, dependent: :restrict_with_error

  # 获取直接下级分销商（他们的 distributor_path 以当前用户的 path + "/" + 他们的 user_no 结尾，且层级 = 当前层级 + 1）
  def sub_distributors
    return User.none unless is_distributor?
    # 查找所有 distributor_path 以 "当前用户path/" 开头，且层级比当前用户多1级的分销商
    User.where("distributor_path LIKE ?", "#{distributor_path}/%")
        .where("LENGTH(distributor_path) - LENGTH(REPLACE(distributor_path, '/', '')) = ?", distributor_level)
  end

  # 获取直接上级分销商
  def parent_distributor
    parent_no = parent_distributor_no
    return nil unless parent_no.present?
    User.find_by(user_no: parent_no)
  end

  # 推荐的订单（通过 distributor_path 包含该分销商的 user_no）
  def referred_orders
    Order.where("distributor_path LIKE ?", "%#{user_no}%")
  end

  # 验证
  validates :email, presence: true, uniqueness: { case_sensitive: false }
  validates :phone, format: { with: /\A1[3-9]\d{9}\z/, message: '格式不正确' }, allow_blank: true
  validates :user_no, presence: true, uniqueness: true

  # 作用域
  scope :active, -> { where(status: :active) }

  # 回调
  before_validation :set_default_values, on: :create
  before_validation :generate_user_no, on: :create

  # 通过手机号或邮箱查找用户
  def self.find_by_phone_or_email(login)
    where('phone = ? OR email = ?', login, login).first
  end

  # 获取默认收货地址
  def default_address
    addresses.find_by(is_default: true) || addresses.first
  end

  # === 分销商相关方法 ===

  # 成为分销商
  # distributor_path 包含自己：一级分销商 path="A"，二级分销商 path="A/B"，三级分销商 path="A/B/C"
  def become_distributor!(parent_id = nil)
    return false if is_distributor?

    ActiveRecord::Base.transaction do
      self.invitation_code ||= SecureRandom.hex(4).upcase

      if parent_id.present?
        parent = User.find_by(id: parent_id)
        if parent&.is_distributor?
          # 继承父级路径 + 自己的 user_no
          self.distributor_path = "#{parent.distributor_path}/#{user_no}"
        else
          # 无有效上级，成为一级分销商
          self.distributor_path = user_no
        end
      else
        # 无上级，成为一级分销商
        self.distributor_path = user_no
      end

      self.is_distributor = true
      self.distributor_activated_at = Time.current
      save!
    end

    true
  rescue => e
    Rails.logger.error("Failed to become distributor: #{e.message}")
    false
  end

  # 获取分销路径数组（方便遍历）
  def distributor_path_array
    distributor_path.present? ? distributor_path.split('/') : []
  end

  # 获取当前分销商的层级（一级=1，二级=2，三级=3）
  def distributor_level
    return 0 unless is_distributor?
    distributor_path_array.length
  end

  # 从 distributor_path 中获取直接上级的 user_no（倒数第二个元素）
  def parent_distributor_no
    path_array = distributor_path_array
    return nil if path_array.length < 2
    path_array[-2]
  end

  # 获取团队总人数（所有层级的下级）
  def team_count
    return 0 unless is_distributor?
    User.where("distributor_path LIKE ?", "#{distributor_path}/%").count
  end

  # 通过邀请码找到分销商
  def self.find_distributor_by_invitation_code(code)
    return nil if code.blank?
    User.find_by(invitation_code: code, is_distributor: true)
  end

  # 统计数据
  def distribution_stats
    {
      total_commission_earned: total_commission_earned || 0,
      available_commission: available_commission || 0,
      sub_distributors_count: sub_distributors.count,
      total_orders_count: referred_orders.count,
      pending_commission: commission_records.pending.sum(:commission_amount)
    }
  end

  private

  def set_default_values
    self.name = email.split('@').first if name.blank? && email.present?
  end

  def generate_user_no
    self.user_no ||= BSON::ObjectId.new.to_s
  end
end
