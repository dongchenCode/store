# frozen_string_literal: true

# 微信公众号 JS SDK 服务
# 用于 H5 页面调用微信 JS SDK
class WechatJsSdkService
  DEFAULT_APP_KEY = 'jlh'

  class Error < StandardError; end

  class Request < ::HTTPartyBase
  end

  class << self
    # 获取 JS SDK 配置
    # @param url [String] 当前页面 URL（不含 hash）
    # @param app_key [String] 公众号标识
    # @return [Hash] { app_id, timestamp, nonce_str, signature }
    # @raise [WechatJsSdkService::Error] 配置错误或获取失败
    def get_js_config(url, app_key: DEFAULT_APP_KEY)
      config = mp_config(app_key)
      raise Error, '公众号配置不存在' unless config

      jsapi_ticket = get_jsapi_ticket(app_key: app_key)

      nonce_str = SecureRandom.hex(16)
      timestamp = Time.now.to_i.to_s

      # 按照微信要求的字段顺序拼接签名字符串
      sign_str = "jsapi_ticket=#{jsapi_ticket}&noncestr=#{nonce_str}&timestamp=#{timestamp}&url=#{url}"
      signature = Digest::SHA1.hexdigest(sign_str)

      {
        app_id: config.appid,
        timestamp: timestamp,
        nonce_str: nonce_str,
        signature: signature
      }
    end

    # 获取 jsapi_ticket
    # @param app_key [String] 公众号标识
    # @return [String] jsapi_ticket
    # @raise [WechatJsSdkService::Error] 获取失败
    def get_jsapi_ticket(app_key: DEFAULT_APP_KEY)
      cache_key = "wechat:mp:#{app_key}:jsapi_ticket"

      # 先从缓存获取
      cached_ticket = Rails.cache.read(cache_key)
      return cached_ticket if cached_ticket.present?

      access_token = get_access_token(app_key: app_key)

      url = 'https://api.weixin.qq.com/cgi-bin/ticket/getticket'
      params = {
        access_token: access_token,
        type: 'jsapi'
      }

      result = safe_request { Request.get(url, query: params, timeout: 10) }
      check_wechat_error!(result, 'get_jsapi_ticket')

      ticket = result['ticket']
      expires_in = result['expires_in'].to_i - 300 # 提前 5 分钟过期

      # 缓存 jsapi_ticket
      Rails.cache.write(cache_key, ticket, expires_in: expires_in.seconds)

      ticket
    end

    # 获取公众号 access_token
    # @param app_key [String] 公众号标识
    # @return [String] access_token
    # @raise [WechatJsSdkService::Error] 获取失败
    def get_access_token(app_key: DEFAULT_APP_KEY)
      cache_key = "wechat:mp:#{app_key}:access_token"

      # 先从缓存获取
      cached_token = Rails.cache.read(cache_key)
      return cached_token if cached_token.present?

      config = mp_config(app_key)
      raise Error, '公众号配置不存在' unless config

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

    # 获取公众号配置
    # @param app_key [String] 公众号标识
    # @return [Config] 包含 appid 和 secret 的配置对象
    def mp_config(app_key)
      Settings.wechat.mp.send(app_key)
    rescue StandardError
      nil
    end

    # 安全执行 HTTP 请求
    def safe_request
      response = yield
      JSON.parse(response.body)
    rescue StandardError => e
      Rails.logger.error "[WechatJsSdkService] Request exception: #{e.message}"
      raise Error, '网络请求失败'
    end

    # 检查微信接口返回的错误码
    def check_wechat_error!(result, action)
      return if result['errcode'].blank? || result['errcode'] == 0

      Rails.logger.error "[WechatJsSdkService] #{action} error: #{result}"
      raise Error, result['errmsg'] || '微信接口调用失败'
    end
  end
end
