# frozen_string_literal: true

class AddSceneToCoupons < ActiveRecord::Migration[7.1]
  def change
    add_column :coupons, :scene, :integer, null: false, default: 0, comment: '场景: 0-通用领取, 1-新用户注册, 2-活动赠送, 3-定向发放'
    add_index :coupons, :scene
  end
end
