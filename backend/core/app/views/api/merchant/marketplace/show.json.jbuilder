json.success true
json.message '获取货架商品详情成功'

json.data do
  json.partial! 'api/merchant/shared/product', product: @product

  # 商户信息
  if @merchant
    json.merchant do
      json.id @merchant.id
      json.name @merchant.name
      json.logo @merchant.logo
      json.description @merchant.description
      json.status @merchant.status
    end
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
