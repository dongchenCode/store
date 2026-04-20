# frozen_string_literal: true

class AddDiscountToVenues < ActiveRecord::Migration[7.1]
  def change
    # 折扣类型：amount_off（满减）、percent_off（满件折）
    add_column :venues, :discount_type, :string

    # 满减：满多少金额
    # 满件折：满多少件
    add_column :venues, :discount_threshold, :decimal, precision: 10, scale: 2

    # 满减：减多少金额
    # 满件折：打几折（如 8.5 表示 85 折）
    add_column :venues, :discount_value, :decimal, precision: 10, scale: 2

    # 折扣是否启用
    add_column :venues, :discount_enabled, :boolean, default: false, null: false

    # 折扣有效期
    add_column :venues, :discount_start_at, :datetime
    add_column :venues, :discount_end_at, :datetime

    # 索引
    add_index :venues, :discount_enabled
    add_index :venues, :discount_type
  end
end
