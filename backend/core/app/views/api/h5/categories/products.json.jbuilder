json.success true
json.data do
  json.category do
    json.id @category.id.to_s
    json.name @category.name
    json.path @category.path
  end

  json.products @products do |product|
    json.id product.id.to_s
    json.name product.name
    json.title product.title
    json.price product.price
    json.original_price product.original_price
    json.image product.images&.first
    json.tags product.tags
    json.category_path product.category_path
    json.sales_count product.sales_count
    # 促销信息
    json.on_promotion product.on_promotion?
    json.min_promotion_price product.min_promotion_price
    json.min_effective_price product.min_effective_price
    json.promotion_tag product.promotion_tag
    # 默认选中的 SKU
    json.default_sku_id product.default_sku_id
    # 分销佣金信息（仅分销商可见）
    if @is_distributor
      rule = @distribution_rules[product.id.to_s]
      if rule
        json.commission do
          json.type rule.commission_type
          json.value rule.commission_value.to_f
          json.estimated rule.calculate_total_commission(amount: product.min_effective_price).to_f
        end
      else
        json.commission nil
      end
    end
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
  json.pagination do
    json.current_page @products.current_page
    json.per_page @products.limit_value
    json.total_pages @products.total_pages
    json.total_count @products.total_count
  end
end
