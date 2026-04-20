# frozen_string_literal: true

class CreateExpressCompanies < ActiveRecord::Migration[7.1]
  def change
    create_table :express_companies do |t|
      t.string :name, null: false, comment: '快递公司名称'
      t.string :code, null: false, comment: '快递100编码'
      t.string :company_type, comment: '公司类型：国内运输商/国际运输商/国际邮政'

      t.timestamps
    end

    add_index :express_companies, :code, unique: true
    add_index :express_companies, :name
    add_index :express_companies, :company_type
  end
end
