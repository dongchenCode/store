json.success true
json.data do
  json.tree @tree
  json.current_level @current_level
  json.max_level @max_level
  json.can_invite @can_invite
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
