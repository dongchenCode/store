json.success true
json.message '下单成功'

json.data do
  json.order_no @order.order_no
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
