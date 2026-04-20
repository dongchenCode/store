json.success true
json.message '获取客户商户关系成功'
json.data do
  json.merchant_relations @merchant_customers do |mc|
    json.merchant_id mc.merchant_id
    json.merchant_name mc.merchant.name
    json.merchant_code mc.merchant.code
    json.orders_count mc.orders_count
    json.total_amount mc.total_amount.to_f
    json.last_order_at mc.last_order_at&.iso8601
    json.created_at mc.created_at.iso8601
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
