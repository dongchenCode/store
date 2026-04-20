json.success true
json.message '获取用户详情成功'
json.data do
  json.user do
    json.id @user.id
    json.email @user.email
    json.phone @user.phone
    json.name @user.name
    json.status @user.status
    json.created_at @user.created_at
    json.updated_at @user.updated_at
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
