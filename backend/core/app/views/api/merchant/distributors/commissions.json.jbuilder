json.success true
json.message '获取佣金记录成功'
json.data do
  json.commissions @records do |record|
    json.id record.id
    json.order_no record.order.order_no
    json.level record.level
    json.commission_type record.commission_type
    json.commission_value record.commission_value.to_f
    json.commission_amount record.commission_amount.to_f
    json.order_amount record.order_amount.to_f
    json.status record.status
    json.created_at record.created_at.iso8601
    json.settled_at record.settled_at&.iso8601
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
  json.pagination do
    json.current_page @records.current_page
    json.total_pages @records.total_pages
    json.total_count @records.total_count
    json.per_page @records.limit_value
  end
end
