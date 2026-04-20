json.success true
json.message "Token exchanged successfully"
json.data do
  json.user do
    json.user_no @user.user_no
    json.phone @user.phone
    json.name @user.name
    json.status @user.status
    json.avatar @user.image
    json.is_distributor @user.is_distributor?
  end
end
json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
