class AddWechatFieldsToUsers < ActiveRecord::Migration[7.1]
  def change
    add_column :users, :wechat_openid, :string, comment: '微信小程序 openid'
    add_column :users, :wechat_unionid, :string, comment: '微信 unionid'

    add_index :users, :wechat_openid, unique: true, where: 'wechat_openid IS NOT NULL'
    add_index :users, :wechat_unionid, where: 'wechat_unionid IS NOT NULL'
  end
end
