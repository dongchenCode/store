json.success true
json.message '获取成功'
json.data do
  json.partial! 'api/merchant/banners/banner', banner: @banner
end
json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
