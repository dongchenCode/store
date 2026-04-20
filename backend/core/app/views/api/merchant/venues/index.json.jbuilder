# frozen_string_literal: true

json.success true
json.message '获取会场列表成功'
json.data do
  json.venues @venues do |venue|
    json.id venue.venue_no
    json.name venue.name
    json.title venue.title
    json.description venue.description
    json.tags venue.tags
    json.section venue.section
    json.section_name venue.section_name
    json.status venue.status
    json.sort_order venue.sort_order
    json.cover_images venue.cover_images || []
    json.products_count venue.products_count
    json.created_at venue.created_at.iso8601
    json.updated_at venue.updated_at.iso8601

    # 折扣信息
    json.discount_enabled venue.discount_enabled
    json.discount_active venue.discount_active?
    json.discount_description venue.discount_description
  end
end
json.meta do
  json.pagination do
    json.current_page @venues.current_page
    json.per_page @venues.limit_value
    json.total_pages @venues.total_pages
    json.total_count @venues.total_count
  end
end
