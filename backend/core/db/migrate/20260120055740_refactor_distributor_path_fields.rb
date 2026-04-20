# frozen_string_literal: true

class RefactorDistributorPathFields < ActiveRecord::Migration[7.1]
  def up
    # 1. 将 users.distributor_path 从数组类型改为字符串类型（斜杠分隔）
    # 先添加新的字符串字段
    add_column :users, :distributor_path_str, :string, comment: '分销路径（斜杠分隔的上级用户no）'

    # 迁移数据：将数组转为斜杠分隔的字符串
    execute <<-SQL
      UPDATE users
      SET distributor_path_str = array_to_string(distributor_path, '/')
      WHERE distributor_path IS NOT NULL AND array_length(distributor_path, 1) > 0
    SQL

    # 删除旧的数组字段
    remove_index :users, :distributor_path
    remove_column :users, :distributor_path

    # 重命名新字段
    rename_column :users, :distributor_path_str, :distributor_path

    # 添加索引（用于前缀匹配查询下级分销商）
    add_index :users, :distributor_path

    # 2. 给订单表添加 distributor_path 快照字段
    add_column :orders, :distributor_path, :string, comment: '分销路径快照（订单创建时的分销关系）'
    add_index :orders, :distributor_path

    # 迁移订单数据：从用户获取当时的分销路径
    execute <<-SQL
      UPDATE orders
      SET distributor_path = u.distributor_path
      FROM users u
      WHERE orders.user_no = u.user_no
        AND u.distributor_path IS NOT NULL
        AND u.distributor_path != ''
    SQL

    # 3. 删除订单表中无用的字段
    remove_index :orders, :distributor_level2_id
    remove_column :orders, :distributor_level2_id

    remove_index :orders, :distributor_no
    remove_column :orders, :distributor_no
  end

  def down
    # 1. 恢复订单表字段
    add_column :orders, :distributor_no, :string
    add_index :orders, :distributor_no

    add_column :orders, :distributor_level2_id, :bigint, comment: '来源分销商ID（二级）'
    add_index :orders, :distributor_level2_id

    # 删除订单的 distributor_path
    remove_index :orders, :distributor_path
    remove_column :orders, :distributor_path

    # 2. 将 users.distributor_path 从字符串改回数组
    # 先添加数组字段
    add_column :users, :distributor_path_arr, :string, array: true, default: [], comment: '分销路径（存储所有上级用户ID）'

    # 迁移数据：将斜杠分隔的字符串转回数组
    execute <<-SQL
      UPDATE users
      SET distributor_path_arr = string_to_array(distributor_path, '/')
      WHERE distributor_path IS NOT NULL AND distributor_path != ''
    SQL

    # 删除字符串字段
    remove_index :users, :distributor_path
    remove_column :users, :distributor_path

    # 重命名数组字段
    rename_column :users, :distributor_path_arr, :distributor_path

    # 添加 GIN 索引
    add_index :users, :distributor_path, using: :gin
  end
end
