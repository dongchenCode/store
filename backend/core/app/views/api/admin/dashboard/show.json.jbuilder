json.success true
json.message '获取控制台数据成功'
json.data do
  json.stats do
    json.total_merchants @stats[:total_merchants]
    json.total_merchant_users @stats[:total_merchant_users]
    json.active_products @stats[:active_products]
    json.pending_products @stats[:pending_products]
    json.banned_products @stats[:banned_products]
    json.total_categories @stats[:total_categories]
    json.total_orders @stats[:total_orders]
    json.total_tickets @stats[:total_tickets]
    json.total_customers @stats[:total_customers]
  end

  json.recent_tickets @recent_tickets do |ticket|
    json.id ticket.id
    json.ticket_no ticket.ticket_no
    json.order_no ticket.order.order_no
    json.request_type ticket.request_type
    json.request_type_text ticket.human_request_type
    json.status ticket.status
    json.status_text ticket.human_status
    json.request_amount ticket.request_amount&.to_f
    json.created_at ticket.created_at.strftime('%Y-%m-%d %H:%M')
  end

  json.pending_products @pending_products do |product|
    json.id product.id.to_s
    json.name product.name
    json.main_image product.images&.first
    json.merchant_name @merchants_map[product.merchant_id]&.name
    json.price product.price&.to_f
    json.created_at product.created_at.strftime('%Y-%m-%d %H:%M')
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
