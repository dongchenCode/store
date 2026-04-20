json.success true
json.data do
  json.id @ticket.id
  json.ticket_no @ticket.ticket_no
  json.status @ticket.status
  json.status_text @ticket.human_status
  json.request_type @ticket.request_type
  json.request_type_text @ticket.human_request_type
  json.reason @ticket.description
  json.description @ticket.description
  json.images @ticket.images || []
  json.refund_amount @ticket.refund_amount.to_f if @ticket.refund_amount
  json.resolution_type @ticket.resolution_type
  json.resolution_type_text @ticket.human_resolution_type
  json.resolution_note @ticket.resolution_note
  json.created_at @ticket.created_at.strftime('%Y-%m-%d %H:%M')
  json.updated_at @ticket.updated_at.strftime('%Y-%m-%d %H:%M')

  # 关联订单信息
  json.order do
    json.order_no @ticket.order.order_no
    json.status @ticket.order.status
    json.status_text @ticket.order.human_status
    json.total_amount @ticket.order.total_amount.to_f
    json.created_at @ticket.order.created_at.strftime('%Y-%m-%d %H:%M')

    json.items @ticket.order.order_items do |item|
      json.id item.id
      json.product_name item.product_snapshot&.dig('name')
      json.product_title item.product_snapshot&.dig('title')
      json.product_image item.product_snapshot&.dig('images')&.first
      json.sku_specs item.sku_specs
      json.quantity item.quantity
      json.unit_price item.unit_price.to_f
    end
  end

  # 退货物流信息
  if @ticket.return_shipment.present?
    json.return_info do
      json.tracking_number @ticket.return_shipment.tracking_number
      json.shipping_company @ticket.return_shipment.shipping_company
      json.shipping_company_name @ticket.return_shipment.shipping_company_name
      json.returned_at @ticket.returned_at&.strftime('%Y-%m-%d %H:%M')
      json.tracking_state @ticket.return_shipment.status_text
      json.tracking_data @ticket.return_shipment.tracking_data
    end
  end

  # 换货物流信息
  if @ticket.exchange_shipment.present?
    json.exchange_info do
      json.shipping_company @ticket.exchange_shipment.shipping_company
      json.shipping_company_name @ticket.exchange_shipment.shipping_company_name
      json.tracking_number @ticket.exchange_shipment.tracking_number
      json.shipped_at @ticket.exchange_shipped_at&.strftime('%Y-%m-%d %H:%M')
      json.tracking_state @ticket.exchange_shipment.status_text
      json.tracking_data @ticket.exchange_shipment.tracking_data
    end
  end

  # 工单日志
  json.logs @ticket.logs.order(created_at: :desc) do |log|
    json.id log.id
    json.action log.action_text
    json.content log.content
    json.operator_name log.operator_name
    json.created_at log.created_at.strftime('%Y-%m-%d %H:%M')
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
