max_level = DistributionSetting.max_distributor_level
user_level = distributor.distributor_level

json.id distributor.user_no
json.name distributor.name
json.email distributor.email
json.phone distributor.phone
json.avatar distributor.image
json.is_distributor distributor.is_distributor
json.invitation_code distributor.invitation_code
json.distributor_activated_at distributor.distributor_activated_at&.iso8601
json.total_commission_earned distributor.total_commission_earned.to_f
json.available_commission distributor.available_commission.to_f
json.pending_commission distributor.commission_records.pending.sum(:commission_amount).to_f
json.sub_distributors_count distributor.sub_distributors.count
json.team_count distributor.team_count
json.total_orders_count distributor.referred_orders.count
json.distributor_level user_level
json.max_level max_level
json.can_invite user_level < max_level

if distributor.parent_distributor
  json.parent_distributor do
    json.id distributor.parent_distributor.user_no
    json.name distributor.parent_distributor.name
  end
else
  json.parent_distributor nil
end
