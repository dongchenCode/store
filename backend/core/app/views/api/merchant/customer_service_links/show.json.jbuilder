# frozen_string_literal: true

json.success true
json.message '操作成功'
json.data do
  json.link do
    json.id @link.id
    json.name @link.name
    json.url @link.url
    json.status @link.status
    json.position @link.position
    json.created_at @link.created_at.iso8601
    json.updated_at @link.updated_at.iso8601
  end
end
json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
