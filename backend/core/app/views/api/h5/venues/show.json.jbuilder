json.success true
json.data do
  json.id @venue.venue_no
  json.name @venue.name
  json.title @venue.name
  json.description @venue.description
  json.section @venue.section
  json.cover_images @venue.cover_images

  # 折扣信息（仅返回有效的折扣）
  if @venue.discount_active?
    json.discount do
      json.type @venue.discount_type
      json.type_name @venue.discount_type_name
      json.threshold @venue.discount_threshold.to_f
      json.value @venue.discount_value.to_f
      json.description @venue.discount_description
      json.start_at @venue.discount_start_at&.iso8601
      json.end_at @venue.discount_end_at&.iso8601
    end
  else
    json.discount nil
  end
end

json.meta do
  json.request_id ApiResponse.request_id
  json.timestamp ApiResponse.timestamp.iso8601
end
