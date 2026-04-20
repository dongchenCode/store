json.id product.id.to_s
json.merchant_id product.merchant_id
json.name product.name
json.title product.title
json.description product.description
json.category_path product.category_path
json.price product.price.to_f
json.original_price product.original_price&.to_f
json.status product.status
json.reject_reason product.reject_reason
json.tags product.tags
json.images product.images
json.stock product.stock
json.sales_count product.sales_count
json.sort_order product.sort_order
json.created_at product.created_at.iso8601
json.updated_at product.updated_at.iso8601

# 促销信息
json.on_promotion product.on_promotion?
json.min_promotion_price product.min_promotion_price
json.max_promotion_price product.max_promotion_price
json.promotion_price_range product.promotion_price_range
json.min_effective_price product.min_effective_price
json.promotion_tag product.promotion_tag

# 规格相关字段
json.spec_options product.spec_options

# SKU 列表（包含促销信息）
json.skus product.skus do |sku|
  json.id sku['id']
  json.specs sku['specs']
  json.price sku['price']
  json.original_price sku['original_price']
  json.stock sku['stock']
  json.image sku['image']
  json.is_default sku['is_default'] || false
  json.promotion_price sku['promotion_price']
  json.promotion_start sku['promotion_start']
  json.promotion_end sku['promotion_end']
  json.promotion_tag sku['promotion_tag']
  json.on_promotion product.sku_on_promotion?(sku)
  json.effective_price product.sku_effective_price(sku)
  json.discount_rate product.sku_discount_rate(sku)
end

json.price_range product.price_range

# 自定义字段值
json.custom_field_values product.custom_field_values || {}

# 物流规则
json.shipping_rule product.shipping_rule || {}

# 分销规则
if product.distribution_rule
  json.distribution_rule do
    json.id product.distribution_rule.id
    json.enabled product.distribution_rule.enabled
    json.commission_type product.distribution_rule.commission_type
    json.commission_value product.distribution_rule.commission_value.to_f
    json.start_at product.distribution_rule.start_at&.iso8601
    json.end_at product.distribution_rule.end_at&.iso8601
  end
else
  json.distribution_rule nil
end
