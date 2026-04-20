json.success true
json.message '确认收货成功'

json.data do
  json.order_no @order.order_no
  json.status @order.status
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
