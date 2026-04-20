json.success true
json.message "Embed link generated successfully"
json.data do
  json.embed_url @embed_url
  json.expires_at @expires_at.iso8601
end
json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
