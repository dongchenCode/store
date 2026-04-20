json.success true
json.data do
  json.partial! 'api/h5/distributors/distributor', distributor: @distributor
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
