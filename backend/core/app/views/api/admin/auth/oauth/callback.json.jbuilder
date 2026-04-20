json.success true
json.message 'Login successful'

json.data do
  json.user do
    json.id @resource.id
    json.email @resource.email
    json.name @resource.name
    json.avatar @resource.avatar
    json.status @resource.status
    json.provider @resource.provider
    json.uid @resource.uid
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
