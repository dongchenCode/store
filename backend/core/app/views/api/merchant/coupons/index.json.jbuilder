json.success true
json.message '获取优惠券列表成功'

json.data do
  json.coupons @coupons do |coupon|
    json.partial! 'api/merchant/coupons/coupon', coupon: coupon
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
  json.pagination do
    json.current_page @coupons.current_page
    json.per_page @coupons.limit_value
    json.total_pages @coupons.total_pages
    json.total_count @coupons.total_count
  end
end
