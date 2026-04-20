json.success true
json.message '获取控制台数据成功'
json.data do
  json.stats do
    json.total_products @stats[:total_products]
    json.active_products @stats[:active_products]
    json.pending_shipment_orders @stats[:pending_shipment_orders]
    json.total_customers @stats[:total_customers]
    json.total_orders @stats[:total_orders]
    json.total_tickets @stats[:total_tickets]
  end

  json.embed_config do
    json.secret_key @merchant.secret_key
    json.h5_base_url @merchant.h5_base_url
  end

  json.recent_products @recent_products do |product|
    json.id product.id.to_s
    json.name product.name
    json.price_range do
      json.min product.price_range[:min].to_f
      json.max product.price_range[:max].to_f
    end
    json.stock product.stock
    json.status product.status
    json.status_text product.human_status
    json.images product.images
    json.created_at product.created_at.iso8601
  end

  json.pending_tickets @pending_tickets do |ticket|
    json.id ticket.id
    json.ticket_no ticket.ticket_no
    json.request_type ticket.request_type
    json.request_type_text ticket.human_request_type
    json.status ticket.status
    json.status_text ticket.human_status
    json.description ticket.description
    json.created_at ticket.created_at.iso8601
    json.order do
      json.order_no ticket.order.order_no
      json.total_amount ticket.order.total_amount.to_f
    end
    json.user do
      json.name ticket.user.name
      json.phone ticket.user.phone
    end
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
