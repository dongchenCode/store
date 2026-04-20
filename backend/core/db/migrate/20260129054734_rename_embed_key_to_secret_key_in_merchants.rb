class RenameEmbedKeyToSecretKeyInMerchants < ActiveRecord::Migration[7.1]
  def change
    rename_column :merchants, :embed_key, :secret_key
  end
end
