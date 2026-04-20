json.success true
json.message '获取分类列表成功'
json.data do
  if @tree_mode
    json.categories @category_tree
  else
    json.categories @categories do |category|
      json.id category.id.to_s
      json.name category.name
      json.path category.path
      json.level category.level
      json.products_count category.products_count
    end
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
  json.tree_mode @tree_mode || false
end
