class MigrateUserRelationsToUserNo < ActiveRecord::Migration[7.1]
  def up
    # 1. 为相关表添加 user_no 字段
    add_column :addresses, :user_no, :string
    add_column :orders, :user_no, :string
    add_column :after_sale_tickets, :user_no, :string
    add_column :merchant_customers, :user_no, :string
    add_column :user_coupons, :user_no, :string
    add_column :commission_records, :distributor_no, :string
    add_column :orders, :distributor_no, :string
    add_column :users, :parent_distributor_no, :string

    # 2. 迁移数据：根据 user_id 填充 user_no
    execute <<-SQL
      UPDATE addresses SET user_no = users.user_no
      FROM users WHERE addresses.user_id = users.id;
    SQL

    execute <<-SQL
      UPDATE orders SET user_no = users.user_no
      FROM users WHERE orders.user_id = users.id;
    SQL

    execute <<-SQL
      UPDATE after_sale_tickets SET user_no = users.user_no
      FROM users WHERE after_sale_tickets.user_id = users.id;
    SQL

    execute <<-SQL
      UPDATE merchant_customers SET user_no = users.user_no
      FROM users WHERE merchant_customers.user_id = users.id;
    SQL

    execute <<-SQL
      UPDATE user_coupons SET user_no = users.user_no
      FROM users WHERE user_coupons.user_id = users.id;
    SQL

    execute <<-SQL
      UPDATE commission_records SET distributor_no = users.user_no
      FROM users WHERE commission_records.distributor_id = users.id;
    SQL

    execute <<-SQL
      UPDATE orders SET distributor_no = users.user_no
      FROM users WHERE orders.distributor_id = users.id;
    SQL

    execute <<-SQL
      UPDATE users SET parent_distributor_no = parent.user_no
      FROM users AS parent WHERE users.parent_distributor_id = parent.id;
    SQL

    # 3. 添加非空约束（对于必填字段）
    change_column_null :addresses, :user_no, false
    change_column_null :orders, :user_no, false
    change_column_null :after_sale_tickets, :user_no, false
    change_column_null :merchant_customers, :user_no, false
    change_column_null :user_coupons, :user_no, false
    change_column_null :commission_records, :distributor_no, false

    # 4. 添加索引
    add_index :addresses, :user_no
    add_index :orders, :user_no
    add_index :after_sale_tickets, :user_no
    add_index :merchant_customers, :user_no
    add_index :merchant_customers, [:merchant_id, :user_no], unique: true, name: 'idx_merchant_customers_merchant_user_no'
    add_index :user_coupons, :user_no
    add_index :user_coupons, [:user_no, :status]
    add_index :user_coupons, [:user_no, :coupon_no]
    add_index :commission_records, :distributor_no
    add_index :orders, :distributor_no
    add_index :users, :parent_distributor_no

    # 5. 移除旧的外键约束（如果有）
    remove_foreign_key :addresses, :users, if_exists: true
    remove_foreign_key :orders, :users, if_exists: true
    remove_foreign_key :after_sale_tickets, :users, if_exists: true
    remove_foreign_key :merchant_customers, :users, if_exists: true
    remove_foreign_key :user_coupons, :users, if_exists: true

    # 6. 移除旧的索引和列
    remove_index :addresses, :user_id, if_exists: true
    remove_index :addresses, [:user_id, :is_default], if_exists: true
    remove_index :orders, :user_id, if_exists: true
    remove_index :after_sale_tickets, :user_id, if_exists: true
    remove_index :merchant_customers, :user_id, if_exists: true
    remove_index :merchant_customers, [:merchant_id, :user_id], if_exists: true
    remove_index :user_coupons, :user_id, if_exists: true
    remove_index :user_coupons, [:user_id, :status], if_exists: true
    remove_index :user_coupons, [:user_id, :coupon_no], if_exists: true
    remove_index :commission_records, :distributor_id, if_exists: true
    remove_index :orders, :distributor_id, if_exists: true
    remove_index :users, :parent_distributor_id, if_exists: true

    remove_column :addresses, :user_id
    remove_column :orders, :user_id
    remove_column :after_sale_tickets, :user_id
    remove_column :merchant_customers, :user_id
    remove_column :user_coupons, :user_id
    remove_column :commission_records, :distributor_id
    remove_column :orders, :distributor_id
    remove_column :users, :parent_distributor_id
  end

  def down
    # 恢复旧列
    add_column :addresses, :user_id, :bigint
    add_column :orders, :user_id, :bigint
    add_column :after_sale_tickets, :user_id, :bigint
    add_column :merchant_customers, :user_id, :bigint
    add_column :user_coupons, :user_id, :bigint
    add_column :commission_records, :distributor_id, :bigint
    add_column :orders, :distributor_id, :bigint
    add_column :users, :parent_distributor_id, :bigint

    # 根据 user_no 恢复 user_id
    execute <<-SQL
      UPDATE addresses SET user_id = users.id
      FROM users WHERE addresses.user_no = users.user_no;
    SQL

    execute <<-SQL
      UPDATE orders SET user_id = users.id
      FROM users WHERE orders.user_no = users.user_no;
    SQL

    execute <<-SQL
      UPDATE after_sale_tickets SET user_id = users.id
      FROM users WHERE after_sale_tickets.user_no = users.user_no;
    SQL

    execute <<-SQL
      UPDATE merchant_customers SET user_id = users.id
      FROM users WHERE merchant_customers.user_no = users.user_no;
    SQL

    execute <<-SQL
      UPDATE user_coupons SET user_id = users.id
      FROM users WHERE user_coupons.user_no = users.user_no;
    SQL

    execute <<-SQL
      UPDATE commission_records SET distributor_id = users.id
      FROM users WHERE commission_records.distributor_no = users.user_no;
    SQL

    execute <<-SQL
      UPDATE orders SET distributor_id = users.id
      FROM users WHERE orders.distributor_no = users.user_no;
    SQL

    execute <<-SQL
      UPDATE users SET parent_distributor_id = parent.id
      FROM users AS parent WHERE users.parent_distributor_no = parent.user_no;
    SQL

    # 恢复索引
    add_index :addresses, :user_id
    add_index :addresses, [:user_id, :is_default]
    add_index :orders, :user_id
    add_index :after_sale_tickets, :user_id
    add_index :merchant_customers, :user_id
    add_index :merchant_customers, [:merchant_id, :user_id], unique: true
    add_index :user_coupons, :user_id
    add_index :user_coupons, [:user_id, :status]
    add_index :user_coupons, [:user_id, :coupon_no]
    add_index :commission_records, :distributor_id
    add_index :orders, :distributor_id
    add_index :users, :parent_distributor_id

    # 移除新列和索引
    remove_index :addresses, :user_no
    remove_index :orders, :user_no
    remove_index :after_sale_tickets, :user_no
    remove_index :merchant_customers, :user_no
    remove_index :merchant_customers, name: 'idx_merchant_customers_merchant_user_no'
    remove_index :user_coupons, :user_no
    remove_index :user_coupons, [:user_no, :status]
    remove_index :user_coupons, [:user_no, :coupon_no]
    remove_index :commission_records, :distributor_no
    remove_index :orders, :distributor_no
    remove_index :users, :parent_distributor_no

    remove_column :addresses, :user_no
    remove_column :orders, :user_no
    remove_column :after_sale_tickets, :user_no
    remove_column :merchant_customers, :user_no
    remove_column :user_coupons, :user_no
    remove_column :commission_records, :distributor_no
    remove_column :orders, :distributor_no
    remove_column :users, :parent_distributor_no
  end
end
