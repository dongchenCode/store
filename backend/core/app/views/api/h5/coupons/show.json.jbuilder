json.success true
json.message '获取优惠券详情成功'

json.data do
  json.coupon do
    json.partial! 'api/h5/coupons/coupon', coupon: @coupon
    json.scope_type @coupon.scope_type
    json.scope_data @coupon.scope_data
    json.stackable @coupon.stackable
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
