json.success true
json.message '获取订单详情成功'

json.data do
  json.order do
    json.id @order.id
    json.order_no @order.order_no
    json.status @order.status
    json.status_text @order.human_status
    json.total_amount @order.total_amount.to_f
    json.product_amount @order.product_amount.to_f
    json.shipping_fee @order.shipping_fee.to_f
    json.discount_amount @order.discount_amount.to_f
    json.coupon_snapshot @order.coupon_snapshot if @order.coupon_snapshot.present?

    # 会场折扣信息
    json.venue_discount_amount @order.venue_discount_amount.to_f

    json.remark @order.remark
    json.created_at @order.created_at.strftime('%Y-%m-%d %H:%M')
    json.shipped_at @order.shipped_at&.strftime('%Y-%m-%d %H:%M')
    json.received_at @order.received_at&.strftime('%Y-%m-%d %H:%M')
    json.completed_at @order.completed_at&.strftime('%Y-%m-%d %H:%M')
    json.cancelled_at @order.cancelled_at&.strftime('%Y-%m-%d %H:%M')

    json.shipping_address @order.shipping_address
    json.shipments_status @order.shipments_status_summary

    # 多包裹物流信息
    json.shipments @order.order_shipments.recent do |shipment|
      json.id shipment.id
      json.shipping_company shipment.shipping_company
      json.shipping_company_name shipment.shipping_company_name
      json.shipping_no shipment.shipping_no
      json.status shipment.status
      json.status_text shipment.status_text
      json.remark shipment.remark
      json.shipped_at shipment.shipped_at&.strftime('%Y-%m-%d %H:%M')
      json.signed_at shipment.signed_at&.strftime('%Y-%m-%d %H:%M')
      json.tracking_data shipment.tracking_data
    end

    json.items @order.order_items do |item|
      json.id item.id
      json.order_item_no item.order_item_no
      json.product_id item.product_id
      json.product_name item.product_snapshot&.dig('name')
      json.product_title item.product_snapshot&.dig('title')
      json.product_image item.product_image
      json.sku_specs item.sku_specs
      json.quantity item.quantity
      json.unit_price item.unit_price.to_f
      json.total_price item.total_price.to_f
      # 促销信息
      json.on_promotion item.on_promotion?
      json.sku_original_price item.sku_original_price
      json.promotion_price item.promotion_price
      json.promotion_tag item.promotion_tag
      json.discount_rate item.discount_rate
      # 商品级别折扣明细
      json.venue_no item.venue_no if item.venue_no
      json.original_price item.original_price.to_f if item.original_price
      json.promotion_discount item.promotion_discount.to_f if item.promotion_discount
      json.venue_discount item.venue_discount.to_f if item.venue_discount
      json.venue_discount_snapshot item.venue_discount_snapshot if item.venue_discount_snapshot.present?
      json.coupon_discount item.coupon_discount.to_f if item.coupon_discount
      json.final_price item.final_price.to_f if item.final_price
    end

    # 关联的售后工单
    json.after_sale_tickets @order.after_sale_tickets.order(created_at: :desc) do |ticket|
      json.id ticket.id
      json.ticket_no ticket.ticket_no
      json.request_type ticket.request_type
      json.request_type_text ticket.human_request_type
      json.status ticket.status
      json.status_text ticket.human_status
      json.request_amount ticket.request_amount&.to_f
      json.refund_amount ticket.refund_amount&.to_f
      json.created_at ticket.created_at.strftime('%Y-%m-%d %H:%M')
    end
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
