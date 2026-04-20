json.success true
json.message '获取客户优惠券列表成功'

json.data do
  json.user_coupons @user_coupons do |user_coupon|
    json.id user_coupon.id
    json.user_coupon_no user_coupon.user_coupon_no
    json.status user_coupon.status
    json.status_text user_coupon.human_status
    json.valid_from user_coupon.valid_from.iso8601
    json.valid_until user_coupon.valid_until.iso8601
    json.used_at user_coupon.used_at&.iso8601
    json.created_at user_coupon.created_at.iso8601

    json.coupon do
      json.id user_coupon.coupon.id
      json.name user_coupon.coupon.name
      json.coupon_type user_coupon.coupon.coupon_type
      json.discount_amount user_coupon.coupon.discount_amount&.to_f
      json.discount_rate user_coupon.coupon.discount_rate&.to_f
      json.min_amount user_coupon.coupon.min_amount&.to_f
      json.max_discount user_coupon.coupon.max_discount&.to_f
    end

    # 发放商户
    json.merchant do
      json.id user_coupon.coupon.merchant.id
      json.name user_coupon.coupon.merchant.name
    end

    # 使用的订单信息
    if user_coupon.order_id.present?
      json.order do
        json.id user_coupon.order.id
        json.order_no user_coupon.order.order_no
        json.total_amount user_coupon.order.total_amount.to_f
        json.created_at user_coupon.order.created_at.iso8601
      end
    else
      json.order nil
    end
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
