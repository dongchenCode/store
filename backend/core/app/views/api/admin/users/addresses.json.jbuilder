json.success true
json.message '获取用户地址列表成功'
json.data do
  json.addresses @addresses do |address|
    json.id address.id
    json.name address.name
    json.phone address.phone
    json.province address.province
    json.city address.city
    json.district address.district
    json.address address.address
    json.postal_code address.postal_code
    json.full_address address.full_address
    json.is_default address.is_default
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
