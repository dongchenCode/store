json.success true
json.message '获取商户用户列表成功'

json.data do
  json.merchant_users @merchant_users do |merchant_user|
    json.partial! 'api/admin/merchant_users/merchant_user', merchant_user: merchant_user
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
  json.pagination ApiResponse.pagination_meta(@merchant_users)
end
