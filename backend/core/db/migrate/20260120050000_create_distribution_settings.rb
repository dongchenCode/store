class CreateDistributionSettings < ActiveRecord::Migration[7.1]
  def change
    create_table :distribution_settings do |t|
      t.string :key, null: false, comment: '设置键'
      t.string :value, comment: '设置值'
      t.text :description, comment: '设置描述'

      t.timestamps
    end

    add_index :distribution_settings, :key, unique: true

    # 插入默认设置
    reversible do |dir|
      dir.up do
        execute <<-SQL
          INSERT INTO distribution_settings (key, value, description, created_at, updated_at)
          VALUES
            ('rule_priority', 'product', '分销规则优先级（product: 商品优先, venue: 会场优先）', NOW(), NOW()),
            ('min_withdrawal_amount', '100', '最低提现金额', NOW(), NOW()),
            ('distributor_approval_required', 'false', '成为分销商是否需要审核', NOW(), NOW());
        SQL
      end
    end
  end
end
