json.success true
json.message '获取订单列表成功'
json.data do
  json.orders @orders do |order|
    json.id order.id
    json.order_no order.order_no
    json.status order.status
    json.status_text order.human_status
    json.shipping_type order.shipping_type
    json.shipping_type_text order.human_shipping_type
    json.total_amount order.total_amount.to_f
    json.product_amount order.product_amount.to_f
    json.shipping_fee order.shipping_fee.to_f

    json.user do
      json.id order.user.id
      json.name order.user.name
      json.phone order.user.phone
    end

    json.merchant do
      json.id order.merchant.id
      json.name order.merchant.name
      json.code order.merchant.code
    end

    json.admin_user do
      if order.admin_user
        json.id order.admin_user.id
        json.name order.admin_user.name
      else
        json.null!
      end
    end

    json.items_count order.order_items.size
    json.item_images order.order_items.first(5).map { |item| item.product_image }
    json.shipped_at order.shipped_at
    json.completed_at order.completed_at
    json.created_at order.created_at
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
