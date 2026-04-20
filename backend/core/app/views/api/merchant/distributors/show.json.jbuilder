json.success true
json.message '获取分销商详情成功'
json.data do
  json.id @distributor.user_no
  json.user_no @distributor.user_no
  json.name @distributor.name
  json.email @distributor.email
  json.phone @distributor.phone
  json.avatar @distributor.image
  json.activated_at @distributor.distributor_activated_at&.iso8601
  json.invitation_code @distributor.invitation_code
  json.distributor_path @distributor.distributor_path
  json.level @distributor.distributor_level

  # 解析分销链路
  path_array = @distributor.distributor_path_array
  if path_array.any?
    path_users = User.where(user_no: path_array).index_by(&:user_no)
    json.path_info path_array.each_with_index.map { |user_no, index|
      u = path_users[user_no]
      { user_no: user_no, name: u&.name || '未知', level: index + 1 }
    }
  else
    json.path_info []
  end

  # 统计数据
  json.total_commission_earned @distributor.total_commission_earned.to_f
  json.available_commission @distributor.available_commission.to_f
  json.sub_distributors_count @distributor.sub_distributors.count
  json.team_count @distributor.team_count
  json.orders_count @distributor.referred_orders.count

  if @distributor.parent_distributor
    json.parent_distributor do
      json.id @distributor.parent_distributor.user_no
      json.name @distributor.parent_distributor.name
    end
  else
    json.parent_distributor nil
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
