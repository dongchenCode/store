class UpdateDistributionRulesForMultiLevel < ActiveRecord::Migration[7.1]
  def change
    # 添加新的单一佣金字段
    add_column :distribution_rules, :commission_type, :string, default: 'percent', comment: '佣金类型（fixed: 固定金额, percent: 百分比）'
    add_column :distribution_rules, :commission_value, :decimal, precision: 10, scale: 2, default: 0, comment: '佣金数值'

    # 添加分销设置
    reversible do |dir|
      dir.up do
        # 迁移现有数据：将 level1 佣金作为新的单一佣金
        execute <<-SQL
          UPDATE distribution_rules
          SET commission_type = level1_commission_type,
              commission_value = level1_commission_value
        SQL

        # 添加分销层级和分佣比例设置
        execute <<-SQL
          INSERT INTO distribution_settings (key, value, description, created_at, updated_at)
          VALUES
            ('max_distributor_level', '3', '分销商最大层级', NOW(), NOW()),
            ('parent_share_ratio', '30', '向上级分销商的分佣比例（百分比）', NOW(), NOW())
          ON CONFLICT (key) DO NOTHING;
        SQL
      end
    end

    # 删除旧的 level1/level2 字段
    remove_column :distribution_rules, :level1_commission_type, :string
    remove_column :distribution_rules, :level1_commission_value, :decimal
    remove_column :distribution_rules, :level2_commission_type, :string
    remove_column :distribution_rules, :level2_commission_value, :decimal
  end
end
