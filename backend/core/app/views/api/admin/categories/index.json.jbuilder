json.success true
json.message '获取分类列表成功'

json.data do
  json.categories @categories do |category|
    json.partial! 'api/admin/categories/category', category: category
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
