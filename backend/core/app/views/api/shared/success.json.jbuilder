# 成功响应模板
# 使用方式: render 'api/shared/success', locals: { message: '...', data: {...} }

json.success true
json.message message if local_assigns[:message].present?

if local_assigns[:data].present?
  json.data data
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601

  if local_assigns[:pagination].present?
    json.pagination do
      json.current_page pagination[:current_page]
      json.per_page pagination[:per_page]
      json.total_pages pagination[:total_pages]
      json.total_count pagination[:total_count]
    end
  end
end
