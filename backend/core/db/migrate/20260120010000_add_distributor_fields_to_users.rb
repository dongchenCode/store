class AddDistributorFieldsToUsers < ActiveRecord::Migration[7.1]
  def change
    add_column :users, :is_distributor, :boolean, default: false, null: false, comment: '是否是分销商'
    add_column :users, :distributor_path, :string, array: true, default: [], comment: '分销路径（存储所有上级用户ID）'
    add_column :users, :parent_distributor_id, :bigint, comment: '直接上级分销商ID'
    add_column :users, :distributor_activated_at, :datetime, comment: '成为分销商的时间'
    add_column :users, :total_commission_earned, :decimal, precision: 10, scale: 2, default: 0, null: false, comment: '累计佣金收益'
    add_column :users, :available_commission, :decimal, precision: 10, scale: 2, default: 0, null: false, comment: '可提现佣金'

    add_index :users, :is_distributor
    add_index :users, :parent_distributor_id
    add_index :users, :distributor_path, using: :gin
  end
end
