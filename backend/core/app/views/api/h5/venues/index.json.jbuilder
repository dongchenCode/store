json.success true
json.data do
  json.venues @venues do |venue|
    json.venue_no venue.venue_no
    json.name venue.name
    json.section venue.section
    json.cover_images venue.cover_images
    json.products_count venue.products_count

    # 折扣信息（仅返回有效的折扣）
    json.discount_active venue.discount_active?
    json.discount_description venue.discount_description if venue.discount_active?

    # 获取前4个商品
    products = venue.products.first(4)
    json.products products do |product|
      json.id product.id.to_s
      json.name product.name
      json.title product.title
      json.price product.price
      json.original_price product.original_price
      json.image product.images&.first
    end
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
