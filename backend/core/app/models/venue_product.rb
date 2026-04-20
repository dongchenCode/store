# frozen_string_literal: true

class VenueProduct < ApplicationRecord
  belongs_to :venue, primary_key: :venue_no, foreign_key: :venue_no

  # 验证
  validates :venue_no, presence: true
  validates :product_id, presence: true
  validates :product_id, uniqueness: { scope: :venue_no, message: '该商品已在会场中' }

  # 作用域
  scope :ordered, -> { order(sort_order: :asc, created_at: :desc) }

  # 获取关联的商品（从 MongoDB）
  def product
    @product ||= Product.find(product_id) if product_id.present?
  rescue Mongoid::Errors::DocumentNotFound
    nil
  end
end
