# frozen_string_literal: true

# 基础 HTTP Service 类，供其他服务继承使用
class HTTPartyBase
  include HTTParty

  # 使用自定义 ThoroughLoggerFormatter（JSON 格式，方便检索）
  logger Rails.logger, :info, :thorough

  # 默认超时设置
  default_timeout 30

  # 默认头部
  headers 'User-Agent' => "Oh my httparty. Version: #{HTTParty::VERSION}"

  # 跟随重定向
  follow_redirects true
end
