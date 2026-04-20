json.success true
json.data do
  json.link do
    json.name @link.name
    json.url @link.url
  end
end
json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
