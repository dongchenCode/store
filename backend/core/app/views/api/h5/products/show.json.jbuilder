json.success true
json.data do
  json.product do
    json.id @product.id.to_s
    json.name @product.name
    json.title @product.title
    json.description @product.description
    json.images @product.images
    json.price @product.price
    json.original_price @product.original_price
    json.price_range @product.price_range
    json.stock @product.stock
    json.sales_count @product.sales_count
    json.category_path @product.category_path
    json.tags @product.tags
    json.merchant_code @product.merchant&.code
    json.merchant_name @product.merchant&.name

    # 物流规则
    json.shipping_rule @product.shipping_rule || {}

    # 促销信息
    json.on_promotion @product.on_promotion?
    json.min_promotion_price @product.min_promotion_price
    json.min_effective_price @product.min_effective_price

    # 默认选中的 SKU
    json.default_sku_id @product.default_sku_id

    # 分销佣金信息（仅分销商可见）
    if @is_distributor && @distribution_rule
      json.commission do
        json.type @distribution_rule.commission_type
        json.value @distribution_rule.commission_value.to_f
        json.estimated @distribution_rule.calculate_total_commission(amount: @product.min_effective_price).to_f
      end
    else
      json.commission nil
    end

    json.spec_options @product.spec_options do |spec|
      json.name spec['name']
      json.values spec['values']
    end

    json.skus @product.skus do |sku|
      json.id sku['id']
      json.specs sku['specs']
      json.price sku['price']
      json.original_price sku['original_price']
      json.stock sku['stock']
      json.image sku['image']
      json.is_default sku['is_default'] || false
      # SKU 促销信息
      json.promotion_price sku['promotion_price']
      json.promotion_start sku['promotion_start']
      json.promotion_end sku['promotion_end']
      json.promotion_tag sku['promotion_tag']
      json.on_promotion @product.sku_on_promotion?(sku)
      json.effective_price @product.sku_effective_price(sku)
      json.discount_rate @product.sku_discount_rate(sku)
    end
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
