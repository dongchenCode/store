# frozen_string_literal: true

json.success true
json.data do
  json.sub_distributors @sub_distributors do |sub|
    json.id sub.user_no
    json.user_no sub.user_no
    json.name sub.name
    json.email sub.email
    json.phone sub.phone
    json.avatar sub.image
    json.level sub.distributor_level
    json.activated_at sub.distributor_activated_at
    json.total_commission sub.total_commission_earned.to_f
    json.team_count sub.team_count
  end
end

json.meta do
  json.pagination do
    json.current_page @sub_distributors.current_page
    json.total_pages @sub_distributors.total_pages
    json.total_count @sub_distributors.total_count
    json.per_page @sub_distributors.limit_value
  end
end
