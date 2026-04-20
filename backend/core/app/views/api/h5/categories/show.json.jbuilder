json.success true
json.data do
  json.category do
    json.id @category.id.to_s
    json.name @category.name
    json.path @category.path
    json.icon @category.icon
  end

  json.children @children do |child|
    json.id child.id.to_s
    json.name child.name
    json.path child.path
    json.icon child.icon
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
