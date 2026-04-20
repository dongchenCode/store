# frozen_string_literal: true

json.success true
json.message '获取会场详情成功'
json.data do
  json.venue do
    json.id @venue.venue_no
    json.name @venue.name
    json.title @venue.title
    json.description @venue.description
    json.tags @venue.tags
    json.section @venue.section
    json.section_name @venue.section_name
    json.status @venue.status
    json.sort_order @venue.sort_order
    json.cover_images @venue.cover_images || []
    json.products_count @venue.products_count
    json.created_at @venue.created_at.iso8601
    json.updated_at @venue.updated_at.iso8601

    # 折扣信息
    json.discount_type @venue.discount_type
    json.discount_type_name @venue.discount_type_name
    json.discount_threshold @venue.discount_threshold&.to_f
    json.discount_value @venue.discount_value&.to_f
    json.discount_enabled @venue.discount_enabled
    json.discount_start_at @venue.discount_start_at&.iso8601
    json.discount_end_at @venue.discount_end_at&.iso8601
    json.discount_active @venue.discount_active?
    json.discount_description @venue.discount_description

    # 分销规则
    json.distribution_rule_priority @venue.distribution_rule_priority
    if @venue.distribution_rule
      json.distribution_rule do
        json.id @venue.distribution_rule.id
        json.enabled @venue.distribution_rule.enabled
        json.commission_type @venue.distribution_rule.commission_type
        json.commission_value @venue.distribution_rule.commission_value.to_f
        json.start_at @venue.distribution_rule.start_at&.iso8601
        json.end_at @venue.distribution_rule.end_at&.iso8601
      end
    else
      json.distribution_rule nil
    end
  end
end
