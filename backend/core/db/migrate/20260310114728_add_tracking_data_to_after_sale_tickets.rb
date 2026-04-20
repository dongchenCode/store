class AddTrackingDataToAfterSaleTickets < ActiveRecord::Migration[7.1]
  def change
    change_table :after_sale_tickets, bulk: true do |t|
      # 退货物流跟踪
      t.jsonb :return_tracking_data, default: {}
      t.string :return_tracking_state
      t.boolean :return_subscribed, default: false
      t.string :return_subscription_salt

      # 换货物流跟踪
      t.jsonb :exchange_tracking_data, default: {}
      t.string :exchange_tracking_state
      t.boolean :exchange_subscribed, default: false
      t.string :exchange_subscription_salt
    end
  end
end
