json.success true
json.message '获取我的优惠券成功'

json.data do
  json.user_coupons @user_coupons do |user_coupon|
    json.partial! 'api/h5/coupons/user_coupon', user_coupon: user_coupon
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
  json.pagination do
    json.current_page @user_coupons.current_page
    json.per_page @user_coupons.limit_value
    json.total_pages @user_coupons.total_pages
    json.total_count @user_coupons.total_count
  end
end
