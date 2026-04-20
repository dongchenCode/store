json.success true
json.message @message || '优惠券更新成功'

json.data do
  json.coupon do
    json.partial! 'api/merchant/coupons/coupon', coupon: @coupon
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
