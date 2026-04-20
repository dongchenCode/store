json.success true
json.message '获取商品列表成功'

json.data do
  json.products @products do |product|
    json.partial! 'api/admin/shared/product', product: product

    # 额外包含商户信息
    merchant = product.merchant
    if merchant
      json.merchant do
        json.id merchant.id
        json.code merchant.code
        json.name merchant.name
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
