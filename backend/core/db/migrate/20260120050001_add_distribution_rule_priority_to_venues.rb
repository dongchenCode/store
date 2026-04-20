class AddDistributionRulePriorityToVenues < ActiveRecord::Migration[7.1]
  def change
    add_column :venues, :distribution_rule_priority, :string, default: 'product', comment: '分销规则优先级（product: 商品优先, venue: 会场优先）'
  end
end
