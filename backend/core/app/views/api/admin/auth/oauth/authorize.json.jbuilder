json.success true

json.data do
  json.authorize_url @authorize_url
  json.state @state
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
