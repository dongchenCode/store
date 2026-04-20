json.success true
json.data do
  json.list @records do |record|
    json.id record.id
    json.order_no record.order.order_no
    json.level record.level
    json.commission_amount record.commission_amount.to_f
    json.item_amount record.item_amount.to_f
    json.status record.status
    json.status_text I18n.t(record.status, scope: [:enums, :commission_record, :status], default: record.status)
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
