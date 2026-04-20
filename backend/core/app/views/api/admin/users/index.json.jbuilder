json.success true
json.message '获取用户列表成功'
json.data do
  json.users @users do |user|
    json.id user.id
    json.email user.email
    json.phone user.phone
    json.name user.name
    json.status user.status
    json.created_at user.created_at
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
  json.pagination do
    json.current_page @users.current_page
    json.total_pages @users.total_pages
    json.total_count @users.total_count
    json.per_page @users.limit_value
  end
end
