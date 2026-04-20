# frozen_string_literal: true

# 将订单表中的 shipping_company 从快递公司名称转换为快递100编码
class MigrateShippingCompanyToCode < ActiveRecord::Migration[7.1]
  def up
    # 构建名称到编码的映射
    mapping = ExpressCompany.pluck(:name, :code).to_h

    # 批量更新 shipping_company 字段
    Order.where.not(shipping_company: [nil, '']).find_each do |order|
      code = mapping[order.shipping_company]
      if code.present?
        order.update_column(:shipping_company, code)
      else
        # 映射失败，清空物流信息
        Rails.logger.warn "[MigrateShippingCompanyToCode] 无法映射快递公司: #{order.shipping_company}，订单: #{order.order_no}，已清空物流信息"
        order.update_columns(shipping_company: nil, shipping_no: nil)
      end
    end
  end

  def down
    # 构建编码到名称的映射
    mapping = ExpressCompany.pluck(:code, :name).to_h

    Order.where.not(shipping_company: [nil, '']).find_each do |order|
      name = mapping[order.shipping_company]
      order.update_column(:shipping_company, name) if name.present?
    end
  end
end
