json.success true
json.message '获取客户详情成功'
json.data do
  json.customer do
    json.id @customer.user_no
    json.user_no @customer.user_no
    json.name @customer.name
    json.email @customer.email
    json.phone @customer.phone
    json.image @customer.image
    json.status @customer.status
    json.orders_count @customer.orders.count
    json.sign_in_count @customer.sign_in_count
    json.last_sign_in_at @customer.last_sign_in_at&.iso8601
    json.created_at @customer.created_at.iso8601
    json.updated_at @customer.updated_at.iso8601

    json.addresses @customer.addresses do |addr|
      json.id addr.id
      json.name addr.name
      json.phone addr.phone
      json.province addr.province
      json.city addr.city
      json.district addr.district
      json.address addr.address
      json.full_address addr.full_address
      json.is_default addr.is_default
    end

    json.merchant_relations @customer.merchant_customers.includes(:merchant) do |mc|
      json.merchant_id mc.merchant_id
      json.merchant_name mc.merchant.name
      json.orders_count mc.orders_count
      json.total_amount mc.total_amount.to_f
      json.last_order_at mc.last_order_at&.iso8601
    end
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
