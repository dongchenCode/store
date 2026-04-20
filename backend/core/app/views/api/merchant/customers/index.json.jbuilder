json.success true
json.message '获取客户列表成功'
json.data do
  json.customers @customers do |mc|
    json.id mc.user.user_no
    json.user_no mc.user.user_no
    json.name mc.user.name
    json.nickname mc.user.nickname
    json.email mc.user.email
    json.phone mc.user.phone
    json.image mc.user.image
    json.status mc.user.status
    json.is_distributor mc.user.is_distributor?
    json.orders_count mc.orders_count
    json.total_amount mc.total_amount.to_f
    json.last_order_at mc.last_order_at&.iso8601
    json.created_at mc.created_at.iso8601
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
