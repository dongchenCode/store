class AddLmPaymentHostToMerchants < ActiveRecord::Migration[7.1]
  def change
    add_column :merchants, :lm_payment_host, :string, comment: '禄鸣支付服务地址'
  end
end
