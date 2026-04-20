# frozen_string_literal: true

class CustomerServiceLink < ApplicationRecord
  # 状态常量
  enum :status, { inactive: 0, active: 1 }, default: :active

  # 关联
  belongs_to :merchant

  # 验证
  validates :name, presence: true, length: { maximum: 50 }
  validates :url, presence: true, format: { with: URI::DEFAULT_PARSER.make_regexp(%w[http https]), message: '格式不正确' }

  # 作用域
  scope :active, -> { where(status: :active) }
  scope :ordered, -> { order(position: :asc, id: :asc) }

  # 获取随机一个活跃的客服链接
  def self.random_active
    active.order('RANDOM()').first
  end
end
