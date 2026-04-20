json.id category.id.to_s
json.name category.name
json.path category.path
json.level category.level
json.products_count category.products_count

json.children category.children.active do |child|
  json.partial! 'api/admin/categories/category_node', category: child
end
