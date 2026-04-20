json.success true
json.message '获取客户列表成功'
json.data do
  json.customers @customers do |customer|
    json.id customer.user_no
    json.user_no customer.user_no
    json.name customer.name
    json.email customer.email
    json.phone customer.phone
    json.image customer.image
    json.status customer.status
    json.orders_count customer.orders.count
    json.sign_in_count customer.sign_in_count
    json.last_sign_in_at customer.last_sign_in_at&.iso8601
    json.created_at customer.created_at.iso8601
    json.updated_at customer.updated_at.iso8601
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
  json.pagination do
    json.current_page @customers.current_page
    json.total_pages @customers.total_pages
    json.total_count @customers.total_count
    json.per_page @customers.limit_value
  end
end
