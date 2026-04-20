# frozen_string_literal: true

# 微信小程序服务
# 支持多个小程序配置，通过 app_key 区分
#
# 错误处理：所有错误均抛出 WechatService::Error 异常
# 调用方只需 rescue 异常即可，无需检查返回值
class WechatService
  DEFAULT_APP_KEY = 'jlh'

  # 自定义异常类
  class Error < StandardError; end

  class Request < ::HTTPartyBase
  end

  class << self
    # 通过 code 换取 session_key 和 openid
    # @param code [String] 小程序登录时获取的 code
    # @param app_key [String] 小程序标识，默认为 'jlh'
    # @return [Hash] { openid: String, session_key: String, unionid: String }
    # @raise [WechatService::Error] 配置错误或微信接口返回错误
    def code2session(code, app_key: DEFAULT_APP_KEY)
      config = miniprogram_config(app_key)
      raise Error, '小程序配置不存在' unless config

      url = 'https://api.weixin.qq.com/sns/jscode2session'
      params = {
        appid: config.appid,
        secret: config.secret,
        js_code: code,
        grant_type: 'authorization_code'
      }

      result = safe_request { Request.get(url, query: params, timeout: 10) }
      check_wechat_error!(result, 'code2session')

      {
        openid: result['openid'],
        session_key: result['session_key'],
        unionid: result['unionid']
      }
    end

    # 获取手机号
    # @param code [String] 手机号授权的 code
    # @param app_key [String] 小程序标识（如 'jlh'）
    # @return [Hash] { phone_number: String, country_code: String }
    # @raise [WechatService::Error] 获取 access_token 失败或微信接口返回错误
    def get_phone_number(code, app_key: DEFAULT_APP_KEY)
      access_token = get_access_token(app_key: app_key)

      url = "https://api.weixin.qq.com/wxa/business/getuserphonenumber?access_token=#{access_token}"

      result = safe_request do
        Request.post(
          url,
          body: { code: code }.to_json,
          headers: { 'Content-Type' => 'application/json' },
          timeout: 10
        )
      end
      check_wechat_error!(result, 'get_phone_number')

      phone_info = result['phone_info']
      {
        phone_number: phone_info['purePhoneNumber'] || phone_info['phoneNumber'],
        country_code: phone_info['countryCode']
      }
    end

    # 获取小程序全局唯一后台接口调用凭据
    # @param app_key [String] 小程序标识（如 'jlh'）
    # @return [String] access_token
    # @raise [WechatService::Error] 微信接口返回错误
    def get_access_token(app_key: DEFAULT_APP_KEY)
      cache_key = "wechat:miniprogram:#{app_key}:access_token"

      # 先从缓存获取
      cached_token = Rails.cache.read(cache_key)
      return cached_token if cached_token.present?

      config = miniprogram_config(app_key)
      raise Error, '小程序配置不存在' unless config

      url = 'https://api.weixin.qq.com/cgi-bin/token'
      params = {
        grant_type: 'client_credential',
        appid: config.appid,
        secret: config.secret
      }

      result = safe_request { Request.get(url, query: params, timeout: 10) }
      check_wechat_error!(result, 'get_access_token')

      access_token = result['access_token']
      expires_in = result['expires_in'].to_i - 300 # 提前 5 分钟过期

      # 缓存 access_token
      Rails.cache.write(cache_key, access_token, expires_in: expires_in.seconds)

      access_token
    end

    private

    # 获取指定小程序的配置
    # @param app_key [String] 小程序标识（如 'jlh'）
    # @return [Config] 包含 appid 和 secret 的配置对象
    def miniprogram_config(app_key)
      Settings.wechat.miniprogram.send(app_key)
    end

    # 安全执行 HTTP 请求，捕获网络异常
    # @yield 执行 HTTP 请求的 block
    # @return [Hash] 解析后的响应
    # @raise [WechatService::Error] 网络请求失败
    def safe_request
      response = yield
      JSON.parse(response.body)
    rescue StandardError => e
      Rails.logger.error "[WechatService] Request exception: #{e.message}"
      raise Error, '网络请求失败'
    end

    # 检查微信接口返回的错误码
    # @param result [Hash] 微信接口返回结果
    # @param action [String] 操作名称，用于日志
    # @raise [WechatService::Error] 微信接口返回错误
    def check_wechat_error!(result, action)
      return if result['errcode'].blank? || result['errcode'] == 0

      Rails.logger.error "[WechatService] #{action} error: #{result}"
      raise Error, result['errmsg'] || '微信接口调用失败'
    end
  end
end
