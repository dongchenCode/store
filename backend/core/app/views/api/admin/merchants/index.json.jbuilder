json.success true
json.message '获取商户列表成功'

json.data do
  json.merchants @merchants do |merchant|
    json.partial! 'api/admin/merchants/merchant', merchant: merchant
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
  json.pagination ApiResponse.pagination_meta(@merchants)
end
