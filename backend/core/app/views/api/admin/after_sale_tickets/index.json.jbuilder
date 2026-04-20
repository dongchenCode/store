json.success true
json.message '获取工单列表成功'
json.data do
  json.tickets @tickets do |ticket|
    json.id ticket.id
    json.ticket_no ticket.ticket_no
    json.request_type ticket.request_type
    json.request_type_text ticket.human_request_type
    json.status ticket.status
    json.status_text ticket.human_status
    json.description ticket.description
    json.images ticket.images
    json.refund_amount ticket.refund_amount
    json.resolution_type ticket.resolution_type
    json.resolution_type_text ticket.human_resolution_type
    json.resolution_note ticket.resolution_note
    json.created_at ticket.created_at
    json.handled_at ticket.handled_at
    json.closed_at ticket.closed_at

    json.order do
      json.id ticket.order.id
      json.order_no ticket.order.order_no
      json.total_amount ticket.order.total_amount.to_f
      json.status ticket.order.status
    end

    json.user do
      json.id ticket.user.id
      json.name ticket.user.name
      json.phone ticket.user.phone
    end

    json.merchant do
      json.id ticket.merchant.id
      json.name ticket.merchant.name
    end

    json.initiator_type ticket.initiator_type
    json.initiator_name ticket.initiator_name
    json.handler_type ticket.handler_type
    json.handler_name ticket.handler_name
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
  json.pagination do
    json.current_page @tickets.current_page
    json.per_page @tickets.limit_value
    json.total_pages @tickets.total_pages
    json.total_count @tickets.total_count
  end
end
