# frozen_string_literal: true

class RefactorDistributorPathToIncludeSelf < ActiveRecord::Migration[7.1]
  def up
    # 迁移现有分销商的 distributor_path，让它包含自己的 user_no
    # 旧格式：一级分销商 path=nil，二级分销商 path="A"（A是上级）
    # 新格式：一级分销商 path="自己"，二级分销商 path="A/自己"

    execute <<~SQL
      UPDATE users
      SET distributor_path =
        CASE
          WHEN distributor_path IS NULL OR distributor_path = '' THEN user_no
          ELSE CONCAT(distributor_path, '/', user_no)
        END
      WHERE is_distributor = TRUE;
    SQL

    # 移除 parent_distributor_no 字段的索引和列
    remove_index :users, :parent_distributor_no, if_exists: true
    remove_column :users, :parent_distributor_no
  end

  def down
    # 恢复 parent_distributor_no 字段
    add_column :users, :parent_distributor_no, :string

    # 从新格式的 distributor_path 中恢复 parent_distributor_no
    # 新格式 path="A/B/C"，C 是自己，B 是直接上级
    execute <<~SQL
      UPDATE users
      SET parent_distributor_no =
        CASE
          WHEN distributor_path IS NOT NULL
               AND distributor_path LIKE '%/%'
          THEN SUBSTRING_INDEX(SUBSTRING_INDEX(distributor_path, '/', -2), '/', 1)
          ELSE NULL
        END
      WHERE is_distributor = TRUE;
    SQL

    # 恢复旧格式的 distributor_path（移除最后一个元素即自己）
    execute <<~SQL
      UPDATE users
      SET distributor_path =
        CASE
          WHEN distributor_path IS NOT NULL
               AND distributor_path LIKE '%/%'
          THEN SUBSTRING_INDEX(distributor_path, '/', LENGTH(distributor_path) - LENGTH(REPLACE(distributor_path, '/', '')))
          ELSE NULL
        END
      WHERE is_distributor = TRUE;
    SQL

    add_index :users, :parent_distributor_no
  end
end
