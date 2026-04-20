json.success true
json.data do
  json.items @cart_items do |cart_item|
    product = cart_item.product
    sku = cart_item.sku

    json.id cart_item.id
    json.product_id cart_item.product_id
    json.sku_id cart_item.sku_id
    json.quantity cart_item.quantity
    json.venue_no cart_item.venue_no
    json.merchant_code cart_item.merchant_code

    if product&.active? && sku
      json.valid true
      json.name product.name
      json.title product.title
      json.image sku['image'] || product.images&.first
      json.sku_name sku['specs']&.values&.join(' / ')
      json.price sku['price'].to_f
      json.original_price sku['original_price']&.to_f
      json.stock sku['stock'].to_i

      # 促销信息
      json.on_promotion cart_item.on_promotion?
      if cart_item.on_promotion?
        json.promotion_price sku['promotion_price'].to_f
        json.promotion_tag sku['promotion_tag']
        json.effective_price cart_item.effective_price
      else
        json.promotion_price nil
        json.promotion_tag nil
        json.effective_price sku['price'].to_f
      end

      # 物流规则
      json.shipping_rule product.shipping_rule || {}
    else
      json.valid false
      json.name product&.name
      json.title product&.title
      json.image nil
      json.sku_name nil
      json.price 0
      json.original_price nil
      json.stock 0
      json.on_promotion false
      json.promotion_price nil
      json.promotion_tag nil
      json.effective_price 0
    end
  end

  # 汇总信息
  valid_items = @cart_items.select(&:valid_product?)
  json.summary do
    json.total_count valid_items.sum(&:quantity)
    json.total_price valid_items.sum { |item| item.effective_price * item.quantity }
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
