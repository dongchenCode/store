json.id merchant_user.id
json.name merchant_user.name
json.email merchant_user.email
json.phone merchant_user.phone
json.avatar merchant_user.avatar
json.status merchant_user.status
json.trusted merchant_user.trusted
json.sign_in_count merchant_user.sign_in_count
json.last_sign_in_at merchant_user.last_sign_in_at&.iso8601
json.created_at merchant_user.created_at.iso8601
json.updated_at merchant_user.updated_at.iso8601

json.merchants merchant_user.merchant_user_merchants.includes(:merchant) do |mum|
  json.id mum.merchant.id
  json.code mum.merchant.code
  json.name mum.merchant.name
  json.status mum.merchant.status
  json.is_primary mum.is_primary
end
