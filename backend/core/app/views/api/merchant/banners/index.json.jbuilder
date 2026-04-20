json.success true
json.message '获取成功'
json.data do
  json.banners @banners do |banner|
    json.partial! 'api/merchant/banners/banner', banner: banner
  end
end
json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
  json.pagination do
    json.current_page @banners.current_page
    json.per_page @banners.limit_value
    json.total_pages @banners.total_pages
    json.total_count @banners.total_count
  end
end
