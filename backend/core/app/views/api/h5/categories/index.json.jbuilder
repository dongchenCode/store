json.success true
json.data do
  json.categories @categories do |category|
    json.id category.id.to_s
    json.name category.name
    json.path category.path
    json.icon category.icon

    # 获取子分类
    children = Category.active.children_of(category.path).ordered
    json.children children do |child|
      json.id child.id.to_s
      json.name child.name
      json.path child.path
    end
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
