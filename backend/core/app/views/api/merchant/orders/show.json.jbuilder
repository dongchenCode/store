json.success true
json.message '获取订单详情成功'
json.data do
  json.order do
    json.id @order.id
    json.order_no @order.order_no
    json.status @order.status
    json.status_text @order.human_status
    json.shipping_type @order.shipping_type
    json.shipping_type_text @order.human_shipping_type
    json.total_amount @order.total_amount.to_f
    json.product_amount @order.product_amount.to_f
    json.shipping_fee @order.shipping_fee.to_f
    json.discount_amount @order.discount_amount.to_f
    json.coupon_snapshot @order.coupon_snapshot if @order.coupon_snapshot.present?
    json.venue_discount_amount @order.venue_discount_amount.to_f
    json.remark @order.remark

    json.user do
      json.id @order.user.id
      json.name @order.user.name
      json.phone @order.user.phone
    end

    json.admin_user do
      if @order.admin_user
        json.id @order.admin_user.id
        json.name @order.admin_user.name
      else
        json.null!
      end
    end

    json.shipping_address @order.shipping_address
    json.shipped_at @order.shipped_at
    json.completed_at @order.completed_at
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
      json.shipped_at shipment.shipped_at
      json.signed_at shipment.signed_at
      json.tracking_data shipment.tracking_data
    end

    json.items @order.order_items do |item|
      json.id item.id
      json.product_id item.product_id
      json.product_name item.product_name
      json.product_image item.product_image
      json.product_snapshot item.product_snapshot
      json.sku_id item.sku_id
      json.sku_specs item.sku_specs
      json.quantity item.quantity
      json.unit_price item.unit_price.to_f
      json.total_price item.total_price.to_f
      # 促销信息
      json.on_promotion item.on_promotion?
      json.original_price item.original_price.to_f if item.original_price
      json.promotion_discount item.promotion_discount.to_f if item.promotion_discount
      json.promotion_price item.promotion_price
      json.promotion_tag item.promotion_tag
      json.discount_rate item.discount_rate
      # 商品级别折扣明细
      json.venue_no item.venue_no if item.venue_no
      json.venue_discount item.venue_discount.to_f if item.venue_discount
      json.venue_discount_snapshot item.venue_discount_snapshot if item.venue_discount_snapshot.present?
      json.coupon_discount item.coupon_discount.to_f if item.coupon_discount
      json.final_price item.final_price.to_f if item.final_price
    end

    json.created_at @order.created_at
    json.updated_at @order.updated_at

    json.after_sale_tickets @order.after_sale_tickets.order(created_at: :desc) do |ticket|
      json.id ticket.id
      json.ticket_no ticket.ticket_no
      json.request_type ticket.request_type
      json.request_type_text ticket.human_request_type
      json.status ticket.status
      json.status_text ticket.human_status
      json.request_amount ticket.request_amount&.to_f
      json.refund_amount ticket.refund_amount&.to_f
      json.created_at ticket.created_at
      json.updated_at ticket.updated_at
    end

    # 分佣记录
    json.commission_records @order.commission_records.order(level: :asc, created_at: :desc) do |record|
      json.id record.id
      json.order_item_no record.order_item_no
      json.product_name record.snapshot&.dig('product_name')
      json.distributor_no record.distributor_no
      json.distributor_name record.distributor&.name
      json.level record.level
      json.item_amount record.item_amount.to_f
      json.commission_amount record.commission_amount.to_f
      json.status record.status
      json.status_text record.human_status
      json.rule_type record.rule_type
      json.commission_type record.commission_type
      json.commission_value record.commission_value.to_f
      json.settled_at record.settled_at
      json.created_at record.created_at
    end

    # 交易流水
    json.payment_transactions @order.payment_transactions.recent do |tx|
      json.id tx.id
      json.transaction_no tx.transaction_no
      json.transaction_type tx.transaction_type
      json.transaction_type_text tx.human_transaction_type
      json.payment_method tx.payment_method
      json.payment_method_text tx.human_payment_method
      json.amount tx.amount
      json.status tx.status
      json.status_text tx.human_status
      json.error_message tx.error_message
      json.remark tx.remark
      json.created_at tx.created_at
    end
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
