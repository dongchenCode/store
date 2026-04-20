json.success true
json.message '获取分类树成功'

json.data do
  json.categories @roots do |root|
    json.partial! 'api/admin/categories/category_node', category: root
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
