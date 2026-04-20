class AddGearboxTokensToAdminUsers < ActiveRecord::Migration[7.1]
  def change
    # gearbox_tokens 存储结构:
    # {
    #   access_token: String,
    #   refresh_token: String,
    #   expires_at: Integer (Unix timestamp),
    #   token_type: String
    # }
    add_column :admin_users, :gearbox_tokens, :jsonb, default: {}
    add_index :admin_users, "(gearbox_tokens->>'expires_at')", name: 'index_admin_users_on_gearbox_token_expiry', using: :btree
  end
end
