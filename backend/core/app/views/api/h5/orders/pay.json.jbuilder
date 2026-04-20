json.success true
json.message '支付成功'
json.data do
  json.order_no @order.order_no
  json.status @order.status
  json.paid_at @order.paid_at&.strftime('%Y-%m-%d %H:%M:%S')
end
json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
