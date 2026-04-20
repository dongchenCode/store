# frozen_string_literal: true

class Banner < ApplicationRecord
  include EnumTranslatable

  belongs_to :merchant

  # 状态枚举
  enum :status, {
    inactive: 0,
    active: 1
  }, default: :inactive

  # 平台枚举
  enum :platform, {
    all: 'all',             # 所有平台
    h5: 'h5',               # H5 端
    miniprogram: 'miniprogram'  # 小程序端
  }, prefix: true

  # 枚举翻译
  translates_enum :status, :platform

  # 验证
  validates :title, presence: true
  validates :image_url, presence: true
  validates :platform, presence: true

  # 作用域
  scope :active, -> { where(status: :active) }
  scope :by_merchant, ->(merchant_id) { where(merchant_id: merchant_id) }
  scope :by_platform, ->(platform) { where(platform: [platform, 'all']) }
  scope :ordered, -> { order(sort_order: :asc, created_at: :desc) }
  scope :in_time_range, -> {
    now = Time.current
    where('(start_at IS NULL OR start_at <= ?) AND (end_at IS NULL OR end_at >= ?)', now, now)
  }

  # 获取指定平台的有效轮播图
  def self.available_for(merchant_id, platform = 'all')
    by_merchant(merchant_id)
      .active
      .by_platform(platform)
      .in_time_range
      .ordered
  end
end
