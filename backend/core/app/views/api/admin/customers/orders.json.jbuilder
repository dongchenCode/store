json.success true
json.message '获取客户订单列表成功'
json.data do
  json.orders @orders do |order|
    json.id order.id
    json.order_no order.order_no
    json.status order.status
    json.status_text order.human_status
    json.total_amount order.total_amount.to_f
    json.items_count order.order_items.size

    json.merchant do
      json.id order.merchant.id
      json.name order.merchant.name
    end

    json.created_at order.created_at.iso8601
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
  json.pagination do
    json.current_page @orders.current_page
    json.total_pages @orders.total_pages
    json.total_count @orders.total_count
    json.per_page @orders.limit_value
  end
end
