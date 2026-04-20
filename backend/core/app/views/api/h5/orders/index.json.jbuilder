json.success true
json.message '获取订单列表成功'

json.data do
  json.orders @orders do |order|
    json.id order.id
    json.order_no order.order_no
    json.status order.status
    json.status_text order.human_status
    json.total_amount order.total_amount.to_f
    json.product_amount order.product_amount.to_f
    json.shipping_fee order.shipping_fee.to_f
    json.created_at order.created_at.strftime('%Y-%m-%d %H:%M')
    json.completed_at order.completed_at&.strftime('%Y-%m-%d %H:%M')

    json.items order.order_items do |item|
      json.id item.id
      json.product_id item.product_id
      json.product_name item.product_snapshot&.dig('name')
      json.product_title item.product_snapshot&.dig('title')
      json.product_image item.product_image
      json.sku_specs item.sku_specs
      json.quantity item.quantity
      json.unit_price item.unit_price.to_f
      json.total_price item.total_price.to_f
    end

    # 售后工单信息
    json.after_sale_tickets order.after_sale_tickets do |ticket|
      json.id ticket.id
      json.ticket_no ticket.ticket_no
      json.request_type ticket.request_type
      json.request_type_text ticket.human_request_type
      json.status ticket.status
      json.status_text ticket.human_status
    end
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
  json.pagination do
    json.current_page @orders.current_page
    json.per_page @orders.limit_value
    json.total_pages @orders.total_pages
    json.total_count @orders.total_count
  end
end
