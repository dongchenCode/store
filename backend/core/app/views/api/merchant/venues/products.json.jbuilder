# frozen_string_literal: true

json.success true
json.message '获取会场商品成功'
json.data do
  json.products @products do |product|
    json.id product[:id]
    json.name product[:name]
    json.title product[:title]
    json.price product[:price]
    json.stock product[:stock]
    json.status product[:status]
    json.images product[:images]
  end
end
