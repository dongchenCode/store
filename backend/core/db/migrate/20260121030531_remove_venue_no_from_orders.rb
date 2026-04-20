class RemoveVenueNoFromOrders < ActiveRecord::Migration[7.1]
  def change
    # 订单级别的 venue_no 不再需要
    # 因为每个 order_item 有各自的 venue_no（支持跨会场下单）
    remove_column :orders, :venue_no, :string
  end
end
