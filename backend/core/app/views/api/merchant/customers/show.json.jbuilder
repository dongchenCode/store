json.success true
json.message '获取客户详情成功'
json.data do
  json.customer do
    json.id @merchant_customer.user.user_no
    json.user_no @merchant_customer.user.user_no
    json.name @merchant_customer.user.name
    json.email @merchant_customer.user.email
    json.phone @merchant_customer.user.phone
    json.image @merchant_customer.user.image
    json.status @merchant_customer.user.status
    json.orders_count @merchant_customer.orders_count
    json.total_amount @merchant_customer.total_amount.to_f
    json.last_order_at @merchant_customer.last_order_at&.iso8601
    json.first_order_at @merchant_customer.created_at.iso8601

    json.addresses @merchant_customer.user.addresses do |addr|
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
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
