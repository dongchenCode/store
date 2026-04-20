class CreateBanners < ActiveRecord::Migration[7.1]
  def change
    create_table :banners do |t|
      t.references :merchant, null: false, foreign_key: true
      t.string :title, null: false, comment: '轮播图标题'
      t.string :image_url, null: false, comment: '图片地址'
      t.string :link_url, comment: '跳转地址（小程序页面路径或外部链接）'
      t.string :platform, default: 'all', null: false, comment: '展示平台: all, h5, miniprogram'
      t.integer :sort_order, default: 0, null: false, comment: '排序'
      t.integer :status, default: 0, null: false, comment: '状态: 0-未启用, 1-已启用'
      t.datetime :start_at, comment: '开始时间'
      t.datetime :end_at, comment: '结束时间'

      t.timestamps
    end

    add_index :banners, [:merchant_id, :platform, :status]
    add_index :banners, [:merchant_id, :sort_order]
  end
end
