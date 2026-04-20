# 错误响应模板
# 使用方式: render 'api/shared/error', locals: { message: '...', error: '...', errors: [...] }

json.success false
json.message message if local_assigns[:message].present?

if local_assigns[:error].present?
  json.error error
end

if local_assigns[:errors].present?
  json.errors errors
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
