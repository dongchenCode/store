json.success true
json.message '获取商户用户详情成功'

json.data do
  json.merchant_user do
    json.partial! 'api/admin/merchant_users/merchant_user', merchant_user: @merchant_user
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
