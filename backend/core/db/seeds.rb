# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

# 创建默认管理员
AdminUser.find_or_create_by!(email: 'admin@deercal.com') do |admin|
  admin.name = 'Super Admin'
  admin.password = 'password123'
  admin.password_confirmation = 'password123'
  admin.status = :active
end

# 创建示例商户
merchant = Merchant.find_or_create_by!(code: 'DEMO0001') do |m|
  m.name = '示例商户'
  m.contact_name = '张三'
  m.contact_phone = '13800138000'
  m.contact_email = 'demo@merchant.com'
  m.address = '北京市朝阳区xxx街道'
  m.description = '这是一个示例商户'
  m.status = :active
end

# 创建商户用户
merchant_user = MerchantUser.find_or_create_by!(email: 'merchant@deercal.com') do |user|
  user.name = '商户管理员'
  user.password = 'password123'
  user.password_confirmation = 'password123'
  user.status = :active
end

# 关联商户用户和商户
unless MerchantUserMerchant.exists?(merchant_user: merchant_user, merchant: merchant)
  MerchantUserMerchant.create!(
    merchant_user: merchant_user,
    merchant: merchant,
    is_primary: true
  )
end

# 创建示例分类
categories = [
  '数码',
  '数码/手机配件',
  '数码/手机配件/保护壳',
  '数码/手机配件/充电器',
  '数码/电脑配件',
  '数码/电脑配件/键盘',
  '数码/电脑配件/鼠标',
  '服装',
  '服装/男装',
  '服装/女装',
  '家居',
  '家居/厨房用品',
  '家居/卧室用品'
]

categories.each do |path|
  Category.find_or_create_by_path(path)
end

# 创建测试用户
user1 = User.find_or_create_by!(email: 'user1@test.com') do |user|
  user.name = '测试用户1'
  user.phone = '13900001111'
  user.password = 'password123'
  user.password_confirmation = 'password123'
  user.status = :active
end

user2 = User.find_or_create_by!(email: 'user2@test.com') do |user|
  user.name = '测试用户2'
  user.phone = '13900002222'
  user.password = 'password123'
  user.password_confirmation = 'password123'
  user.status = :active
end

user3 = User.find_or_create_by!(email: 'user3@test.com') do |user|
  user.name = '测试用户3'
  user.phone = '13900003333'
  user.password = 'password123'
  user.password_confirmation = 'password123'
  user.status = :active
end

# 创建测试用户的收货地址
Address.find_or_create_by!(user: user1, name: '张三', phone: '13900001111') do |addr|
  addr.province = '北京市'
  addr.city = '北京市'
  addr.district = '朝阳区'
  addr.address = '望京SOHO T3 1001室'
  addr.is_default = true
end

Address.find_or_create_by!(user: user2, name: '李四', phone: '13900002222') do |addr|
  addr.province = '上海市'
  addr.city = '上海市'
  addr.district = '浦东新区'
  addr.address = '陆家嘴金融中心 A座 2001室'
  addr.is_default = true
end

# 导入快递公司标准编码数据
express_xlsx = Rails.root.join('docs', '快递100快递公司标准编码.xlsx')
if File.exist?(express_xlsx)
  if ExpressCompany.count.zero?
    puts 'Importing express companies from xlsx...'
    result = ExpressCompany.import_from_xlsx(express_xlsx.to_s)
    puts "Express companies imported: #{result[:imported]}, skipped: #{result[:skipped]}"
  else
    puts "Express companies already exist (#{ExpressCompany.count} records), skipping import."
  end
else
  puts 'Express company xlsx file not found, skipping import.'
end

puts 'Seed data created successfully!'
puts ''
puts 'Admin User: admin@deercal.com / password123'
puts 'Merchant User: merchant@deercal.com / password123'
puts "Demo Merchant: #{merchant.name} (#{merchant.code})"
puts "Categories created: #{Category.count}"
puts "Express companies: #{ExpressCompany.count}"
puts ''
puts 'Test Users:'
puts '  user1@test.com / password123'
puts '  user2@test.com / password123'
