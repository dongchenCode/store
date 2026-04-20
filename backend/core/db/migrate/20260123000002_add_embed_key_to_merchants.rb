# frozen_string_literal: true

class AddEmbedKeyToMerchants < ActiveRecord::Migration[7.1]
  def change
    add_column :merchants, :embed_key, :string, comment: '嵌入接口密钥（用于第三方嵌入签名验证）'
    add_column :merchants, :h5_base_url, :string, comment: 'H5 基础URL（可选，不填则使用默认）'
  end
end
