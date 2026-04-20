json.id user_coupon.id
json.user_coupon_no user_coupon.user_coupon_no
json.coupon_no user_coupon.coupon_no
json.status user_coupon.status
json.status_text user_coupon.human_status
json.valid_from user_coupon.valid_from.iso8601
json.valid_until user_coupon.valid_until.iso8601
json.used_at user_coupon.used_at&.iso8601
json.coupon_snapshot user_coupon.coupon_snapshot

if user_coupon.coupon.present?
  json.coupon do
    json.id user_coupon.coupon.id
    json.name user_coupon.coupon.name
    json.description user_coupon.coupon.description
    json.coupon_type user_coupon.coupon.coupon_type
    json.discount_amount user_coupon.coupon.discount_amount&.to_f
    json.discount_rate user_coupon.coupon.discount_rate&.to_f
    json.min_amount user_coupon.coupon.min_amount&.to_f
    json.merchant_id user_coupon.coupon.merchant_id
  end
end
