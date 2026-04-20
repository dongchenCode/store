json.success true
json.data do
  json.tickets @tickets do |ticket|
    json.id ticket.id
    json.ticket_no ticket.ticket_no
    json.status ticket.status
    json.status_text ticket.human_status
    json.request_type ticket.request_type
    json.request_type_text ticket.human_request_type
    json.reason ticket.description
    json.refund_amount ticket.refund_amount.to_f if ticket.refund_amount
    json.created_at ticket.created_at.strftime('%Y-%m-%d %H:%M')
    json.updated_at ticket.updated_at.strftime('%Y-%m-%d %H:%M')

    # 关联订单信息
    json.order do
      json.order_no ticket.order.order_no
      json.total_amount ticket.order.total_amount.to_f
      json.item_count ticket.order.order_items.count

      # 订单商品列表（用于列表预览）
      json.items ticket.order.order_items do |item|
        json.id item.id
        json.product_image item.product_snapshot&.dig('images')&.first
        json.sku_image item.product_snapshot&.dig('sku_image')
      end
    end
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
