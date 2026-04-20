json.success true
json.message '商品复制成功，已保存为草稿'

json.data do
  json.partial! 'api/merchant/shared/product', product: @new_product
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
