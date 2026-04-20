json.success true
json.message '获取分销商列表成功'
json.data do
  json.distributors @distributors do |user|
    json.id user.user_no
    json.user_no user.user_no
    json.name user.name
    json.email user.email
    json.phone user.phone
    json.avatar user.image
    json.level user.distributor_level
    json.distributor_path user.distributor_path
    # 解析分销链路，返回每个节点的名字和层级
    path_array = user.distributor_path_array
    if path_array.any?
      path_users = User.where(user_no: path_array).index_by(&:user_no)
      json.path_info path_array.each_with_index.map { |user_no, index|
        u = path_users[user_no]
        { user_no: user_no, name: u&.name || '未知', level: index + 1 }
      }
    else
      json.path_info []
    end
    json.activated_at user.distributor_activated_at&.iso8601
    json.total_commission_earned user.total_commission_earned.to_f
    json.available_commission user.available_commission.to_f
    json.sub_distributors_count user.sub_distributors.count
    json.team_count user.team_count
    json.orders_count user.referred_orders.count
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
  json.pagination do
    json.current_page @distributors.current_page
    json.total_pages @distributors.total_pages
    json.total_count @distributors.total_count
    json.per_page @distributors.limit_value
  end
end
