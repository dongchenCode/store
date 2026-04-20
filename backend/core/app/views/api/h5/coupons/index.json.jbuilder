json.success true
json.message '获取优惠券列表成功'

json.data do
  json.coupons @coupons do |coupon|
    json.partial! 'api/h5/coupons/coupon', coupon: coupon

    # 用户已领取数量
    received_count = @user_received_counts[coupon.id] || 0
    json.user_received_count received_count

    # 是否可领取（未达到个人限制）
    can_receive = coupon.per_user_limit.nil? || received_count < coupon.per_user_limit
    json.can_receive can_receive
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
