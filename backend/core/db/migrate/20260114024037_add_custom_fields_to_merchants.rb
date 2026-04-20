class AddCustomFieldsToMerchants < ActiveRecord::Migration[7.1]
  def change
    add_column :merchants, :custom_fields, :jsonb, default: [], null: false
    # custom_fields 结构: [{ name: "字段名", type: "text|number|select", required: false, options: [] }]
  end
end
