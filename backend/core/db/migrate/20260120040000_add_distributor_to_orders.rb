class AddDistributorToOrders < ActiveRecord::Migration[7.1]
  def change
    add_column :orders, :distributor_id, :bigint, comment: '来源分销商ID（一级）'
    add_column :orders, :distributor_level2_id, :bigint, comment: '来源分销商ID（二级）'
    add_column :orders, :total_commission, :decimal, precision: 10, scale: 2, default: 0, comment: '订单总佣金'

    add_index :orders, :distributor_id
    add_index :orders, :distributor_level2_id
  end
end
