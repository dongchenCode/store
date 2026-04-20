json.success true
json.message '获取商品详情成功'

json.data do
  json.product do
    json.partial! 'api/admin/shared/product', product: @product

    # 额外包含商户信息
    merchant = @product.merchant
    if merchant
      json.merchant do
        json.id merchant.id
        json.code merchant.code
        json.name merchant.name
        json.status merchant.status
        json.custom_fields merchant.custom_fields || []
      end
    end

    # 分类层级
    json.category_hierarchy @product.category_hierarchy do |cat|
      json.id cat.id.to_s
      json.name cat.name
      json.path cat.path
      json.level cat.level
    end
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
