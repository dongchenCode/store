class ChangeVenueProductToUseVenueNo < ActiveRecord::Migration[7.1]
  def up
    # 添加 venue_no 列
    add_column :venue_products, :venue_no, :string

    # 迁移数据：将 venue_id 转换为 venue_no
    execute <<-SQL
      UPDATE venue_products
      SET venue_no = venues.venue_no
      FROM venues
      WHERE venue_products.venue_id = venues.id
    SQL

    # 删除原有的唯一索引
    remove_index :venue_products, [:venue_id, :product_id], if_exists: true

    # 添加新的唯一索引
    add_index :venue_products, [:venue_no, :product_id], unique: true

    # 设置 venue_no 为非空
    change_column_null :venue_products, :venue_no, false

    # 删除外键约束（如果存在）
    remove_foreign_key :venue_products, :venues, if_exists: true

    # 删除 venue_id 列
    remove_column :venue_products, :venue_id
  end

  def down
    # 恢复 venue_id 列
    add_reference :venue_products, :venue, foreign_key: true

    # 迁移数据：将 venue_no 转换回 venue_id
    execute <<-SQL
      UPDATE venue_products
      SET venue_id = venues.id
      FROM venues
      WHERE venue_products.venue_no = venues.venue_no
    SQL

    # 删除新的唯一索引
    remove_index :venue_products, [:venue_no, :product_id], if_exists: true

    # 恢复原有的唯一索引
    add_index :venue_products, [:venue_id, :product_id], unique: true

    # 删除 venue_no 列
    remove_column :venue_products, :venue_no
  end
end
