json.success true
json.data do
  json.distributor do
    json.id @distributor.user_no
    json.name @distributor.name
    json.avatar @distributor.image
    json.level @distributor_level
  end
  json.invitation_code @invitation_code
  json.can_invite @can_invite
  json.max_level @max_level
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
