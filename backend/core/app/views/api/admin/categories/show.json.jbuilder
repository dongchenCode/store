json.success true
json.message '获取分类详情成功'

json.data do
  json.category do
    json.partial! 'api/admin/categories/category', category: @category
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
