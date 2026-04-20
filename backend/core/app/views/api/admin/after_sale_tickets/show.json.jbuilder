json.success true
json.message '获取工单详情成功'
json.data do
  json.ticket do
    json.id @ticket.id
    json.ticket_no @ticket.ticket_no
    json.request_type @ticket.request_type
    json.request_type_text @ticket.human_request_type
    json.status @ticket.status
    json.status_text @ticket.human_status
    json.description @ticket.description
    json.reason @ticket.description
    json.images @ticket.images
    json.request_amount @ticket.request_amount
    json.refund_amount @ticket.refund_amount
    json.resolution_type @ticket.resolution_type
    json.resolution_type_text @ticket.human_resolution_type
    json.resolution_note @ticket.resolution_note
    json.created_at @ticket.created_at
    json.handled_at @ticket.handled_at
    json.closed_at @ticket.closed_at
    json.creator_type @ticket.initiator_type

    json.order do
      json.id @ticket.order.id
      json.order_no @ticket.order.order_no
      json.total_amount @ticket.order.total_amount.to_f
      json.product_amount @ticket.order.product_amount.to_f
      json.shipping_fee @ticket.order.shipping_fee.to_f
      json.status @ticket.order.status
      json.status_text @ticket.order.human_status
      json.shipping_address @ticket.order.shipping_address
      json.created_at @ticket.order.created_at
    end

    json.user do
      json.id @ticket.user.id
      json.name @ticket.user.name
      json.phone @ticket.user.phone
    end

    json.merchant do
      json.id @ticket.merchant.id
      json.name @ticket.merchant.name
    end

    json.initiator_type @ticket.initiator_type
    json.initiator_id @ticket.initiator_id
    json.initiator_name @ticket.initiator_name
    json.handler_type @ticket.handler_type
    json.handler_id @ticket.handler_id
    json.handler_name @ticket.handler_name

    json.logs @ticket.logs.oldest do |log|
      json.id log.id
      json.operator_type log.operator_type
      json.operator_name log.operator_name
      json.action log.action
      json.action_text log.action_text
      json.content log.content
      json.remark log.content
      json.images log.images
      json.metadata log.metadata
      json.created_at log.created_at
    end

    # 退货物流信息
    if @ticket.return_shipment.present?
      json.return_info do
        json.tracking_number @ticket.return_shipment.tracking_number
        json.shipping_company @ticket.return_shipment.shipping_company
        json.shipping_company_name @ticket.return_shipment.shipping_company_name
        json.returned_at @ticket.returned_at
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
        json.shipped_at @ticket.exchange_shipped_at
        json.tracking_state @ticket.exchange_shipment.status_text
        json.tracking_data @ticket.exchange_shipment.tracking_data
      end
    end
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
