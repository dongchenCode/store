json.success true
json.message '获取商户详情成功'

json.data do
  json.merchant do
    json.partial! 'api/admin/merchants/merchant', merchant: @merchant
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
