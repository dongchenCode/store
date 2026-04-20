json.success true
json.message '领取优惠券成功'

json.data do
  json.user_coupon do
    json.partial! 'api/h5/coupons/user_coupon', user_coupon: @user_coupon
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
