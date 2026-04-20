json.success true
json.message '获取上传凭证成功'

json.data do
  json.token @upload_token
  json.prefix @upload_prefix
  json.host @upload_host
  json.region @upload_region
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
