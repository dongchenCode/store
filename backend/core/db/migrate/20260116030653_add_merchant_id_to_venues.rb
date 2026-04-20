class AddMerchantIdToVenues < ActiveRecord::Migration[7.1]
  def change
    # 添加 merchant_id 字段，允许为空（兼容现有数据）
    add_reference :venues, :merchant, null: true, foreign_key: true

    # 添加商户+板块的索引，方便按商户查询会场
    add_index :venues, [:merchant_id, :section]
  end
end
