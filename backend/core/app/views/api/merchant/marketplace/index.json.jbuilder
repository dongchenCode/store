json.success true
json.message '获取货架商品列表成功'

json.data do
  json.products @products do |product|
    json.partial! 'api/merchant/shared/product', product: product

    # 添加商户信息
    merchant = @merchants[product.merchant_id]
    if merchant
      json.merchant do
        json.id merchant.id
        json.name merchant.name
        json.logo merchant.logo
        json.status merchant.status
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
