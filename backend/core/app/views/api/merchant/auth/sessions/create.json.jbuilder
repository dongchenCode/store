json.success true
json.message 'Login successful'

json.data do
  json.user do
    json.id @resource.id
    json.email @resource.email
    json.name @resource.name
    json.phone @resource.phone
    json.avatar @resource.avatar
    json.status @resource.status
  end

  json.merchants @resource.active_merchants do |merchant|
    json.id merchant.id
    json.code merchant.code
    json.name merchant.name
    json.logo merchant.logo
  end

  json.primary_merchant do
    primary = @resource.primary_merchant
    if primary
      json.id primary.id
      json.code primary.code
      json.name primary.name
      json.logo primary.logo
    else
      json.null!
    end
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
