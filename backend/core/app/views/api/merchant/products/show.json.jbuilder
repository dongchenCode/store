json.success true
json.message '获取商品详情成功'

json.data do
  json.product do
    json.partial! 'api/merchant/shared/product', product: @product
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
