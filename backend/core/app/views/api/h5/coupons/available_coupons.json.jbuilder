json.success true
json.message '获取可用优惠券成功'

json.data do
  json.user_coupons @available_coupons do |user_coupon|
    json.partial! 'api/h5/coupons/user_coupon', user_coupon: user_coupon
    json.discount_amount user_coupon.calculate_discount(@cart_amount).to_s
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
  json.cart_amount @cart_amount.to_s
end
