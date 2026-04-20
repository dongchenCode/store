# frozen_string_literal: true

json.success true
json.message "发放完成，成功 #{@results[:success].size} 张，失败 #{@results[:failed].size} 张"

json.data do
  json.success_count @results[:success].size
  json.failed_count @results[:failed].size

  json.success @results[:success] do |item|
    json.user_no item[:user_no]
    json.user_coupon_id item[:user_coupon_id]
  end

  json.failed @results[:failed] do |item|
    json.user_no item[:user_no]
    json.error item[:error]
  end
end

json.meta do
  json.request_id request.request_id
  json.timestamp Time.current.iso8601
end
