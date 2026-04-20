json.id merchant.id
json.code merchant.code
json.name merchant.name
json.status merchant.status
json.contact_name merchant.contact_name
json.contact_phone merchant.contact_phone
json.contact_email merchant.contact_email
json.address merchant.address
json.description merchant.description
json.logo merchant.logo
json.created_at merchant.created_at.iso8601
json.updated_at merchant.updated_at.iso8601

json.admins merchant.merchant_users.active do |admin|
  json.id admin.id
  json.name admin.name
  json.email admin.email
end
