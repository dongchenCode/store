json.success true
json.message 'Login successful'

json.data do
  json.user do
    json.id @resource.user_no
    json.email @resource.email
    json.phone @resource.phone
    json.name @resource.name
    json.status @resource.status
    json.avatar @resource.image
    json.is_distributor @resource.is_distributor?
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
