class CreateDistributionRules < ActiveRecord::Migration[7.1]
  def change
    create_table :distribution_rules do |t|
      t.string :target_type, null: false, comment: '规则目标类型（Product/Venue）'
      t.string :target_id, null: false, comment: '规则目标ID（商品ID/会场ID）'
      t.boolean :enabled, default: true, null: false, comment: '是否启用'

      # 一级分销商佣金
      t.string :level1_commission_type, null: false, comment: '一级佣金类型（fixed/percent）'
      t.decimal :level1_commission_value, precision: 10, scale: 2, null: false, comment: '一级佣金值'

      # 二级分销商佣金
      t.string :level2_commission_type, null: false, comment: '二级佣金类型（fixed/percent）'
      t.decimal :level2_commission_value, precision: 10, scale: 2, null: false, comment: '二级佣金值'

      t.datetime :start_at, comment: '开始时间'
      t.datetime :end_at, comment: '结束时间'

      t.timestamps
    end

    add_index :distribution_rules, [:target_type, :target_id]
    add_index :distribution_rules, :enabled
  end
end
