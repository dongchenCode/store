require 'sidekiq/web'
require 'sidekiq-cron'

Sidekiq::Web.use Rack::Auth::Basic do |username, password|
  ActiveSupport::SecurityUtils.secure_compare(
    ::Digest::SHA256.hexdigest(username),
    ::Digest::SHA256.hexdigest(Settings.sidekiq_web_username)
  ) & \
  ActiveSupport::SecurityUtils.secure_compare(
    ::Digest::SHA256.hexdigest(password),
    ::Digest::SHA256.hexdigest(Settings.sidekiq_web_password)
  )
end

SidekiqAlive.setup do |config|
  config.port = 7433
  config.path = '/up'
end

# 定时任务配置
Sidekiq.configure_server do |config|
  config.on(:startup) do
    # 自动完成订单：每天凌晨 1 点执行
    Sidekiq::Cron::Job.create(
      name: 'Auto complete orders - every day at 1am',
      cron: '0 0 1 * * *',
      class: 'AutoCompleteOrdersJob'
    )
  end
end
