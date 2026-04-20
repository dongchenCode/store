# frozen_string_literal: true

# OAuth2 客户端服务
# 处理与 OAuth2 Provider 的交互，包括授权 URL 生成、token 交换、用户信息获取
class Oauth2ClientService
  class Error < StandardError; end
  class ConfigurationError < Error; end
  class TokenExchangeError < Error; end
  class RefreshTokenError < Error; end
  class UserInfoError < Error; end
  class InvalidStateError < Error; end

  SUPPORTED_PROVIDERS = %w[gearbox].freeze
  STATE_EXPIRY = 10.minutes
  TOKEN_EXPIRY_BUFFER = 5.minutes # 提前 5 分钟认为 token 过期

  attr_reader :provider, :config

  def initialize(provider)
    @provider = provider.to_s
    validate_provider!
    @config = load_config
  end

  # 生成授权 URL 和 state
  def generate_authorize_url
    state = generate_state
    url = build_authorize_url(state)
    { authorize_url: url, state: state }
  end

  # 验证 state 参数
  def verify_state!(state)
    return if state.blank?

    cached = Rails.cache.read(state_cache_key(state))
    raise InvalidStateError, 'State parameter is invalid or has expired' if cached.nil?

    Rails.cache.delete(state_cache_key(state))
  end

  # 用 authorization code 换取 token 数据
  def authenticate(code)
    token_data = exchange_code_for_token(code)
    user_info = fetch_user_info(token_data['access_token'])

    # 返回 token_data 和 user_info 以便调用方保存
    {
      token_data: normalize_token_data(token_data),
      user_info: user_info
    }
  end

  # 检查 admin_user 的 gearbox token 是否有效
  def token_valid?(admin_user)
    return false unless admin_user&.gearbox_tokens.present?

    tokens = admin_user.gearbox_tokens
    return false unless tokens['access_token'].present?

    expires_at = tokens['expires_at'].to_i
    return true if expires_at.zero? # 如果没有过期时间，认为有效

    # 提前 5 分钟认为 token 过期
    Time.current.to_i < (expires_at - TOKEN_EXPIRY_BUFFER.to_i)
  end

  # 使用 refresh_token 刷新 access_token
  def refresh_access_token!(admin_user)
    tokens = admin_user&.gearbox_tokens
    raise RefreshTokenError, 'No refresh token available' unless tokens&.dig('refresh_token').present?

    new_token_data = do_refresh_token(tokens['refresh_token'])

    # 更新用户的 gearbox_tokens
    admin_user.update!(gearbox_tokens: normalize_token_data(new_token_data))

    new_token_data
  rescue StandardError => e
    # 刷新失败时清空 gearbox_tokens
    admin_user&.update(gearbox_tokens: {})
    raise RefreshTokenError, "Token refresh failed: #{e.message}"
  end

  # 保存 token 到 admin_user
  def save_tokens!(admin_user, token_data)
    admin_user.update!(gearbox_tokens: token_data)
  end

  # 查找或更新 AdminUser
  def find_admin_user(user_info)
    uid = user_info['sub']&.to_s
    email = user_info['email']
    name = user_info['name']
    nickname = user_info['nickname']
    avatar = user_info['picture']

    return nil if uid.blank?

    # 通过 provider + uid 查找
    admin_user = AdminUser.find_by(provider: provider, uid: uid)

    # 没找到则新建用户
    if admin_user.nil?
      admin_user = AdminUser.new(
        provider: provider,
        uid: uid,
        email: email,
        name: name.presence || nickname.presence || email.split('@').first,
        avatar: avatar,
        password: Devise.friendly_token[0, 20]
      )
      admin_user.save!
    end

    admin_user
  end

  private

  def validate_provider!
    return if SUPPORTED_PROVIDERS.include?(provider)

    raise ConfigurationError, "Provider '#{provider}' is not supported"
  end

  def load_config
    cfg = Settings.oauth2&.send(provider)
    raise ConfigurationError, "Provider '#{provider}' is not properly configured" unless cfg&.client_id.present?

    cfg
  end

  def generate_state
    state = SecureRandom.hex(24)
    Rails.cache.write(state_cache_key(state), { provider: provider, created_at: Time.current }, expires_in: STATE_EXPIRY)
    state
  end

  def state_cache_key(state)
    "oauth_state:#{state}"
  end

  def build_authorize_url(state)
    params = {
      client_id: config.client_id,
      redirect_uri: config.callback_url,
      response_type: 'code',
      scope: config.scope || 'read',
      state: state
    }
    "#{config.site}/oauth/authorize?#{params.to_query}"
  end

  def exchange_code_for_token(code)
    response = http_post("#{config.site}/oauth/token", {
      grant_type: 'authorization_code',
      code: code,
      redirect_uri: config.callback_url,
      client_id: config.client_id,
      client_secret: config.client_secret
    })

    unless response.success?
      error_msg = response.parsed_response['error_description'] ||
                  response.parsed_response['error'] ||
                  'Token exchange failed'
      raise TokenExchangeError, error_msg
    end

    response.parsed_response
  end

  def fetch_user_info(access_token)
    response = http_get("#{config.site}/oauth/userinfo", {
      'Authorization' => "Bearer #{access_token}"
    })

    raise UserInfoError, 'Failed to fetch user info' unless response.success?

    parsed = response.parsed_response
    parsed.is_a?(Hash) && parsed['data'] ? parsed['data'] : parsed
  end

  def http_post(url, body)
    HTTPartyBase.post(url, http_options.merge(body: body))
  end

  def http_get(url, headers = {})
    options = http_options
    options[:headers].merge!(headers)
    HTTPartyBase.get(url, options)
  end

  def http_options
    options = {
      headers: {
        'Content-Type' => 'application/x-www-form-urlencoded',
        'Accept' => 'application/json'
      },
      timeout: 30
    }
    options[:verify] = false if Rails.env.development?
    options
  end

  # 使用 refresh_token 获取新的 access_token
  def do_refresh_token(refresh_token)
    response = http_post("#{config.site}/oauth/token", {
      grant_type: 'refresh_token',
      refresh_token: refresh_token,
      client_id: config.client_id,
      client_secret: config.client_secret
    })

    unless response.success?
      error_msg = response.parsed_response['error_description'] ||
                  response.parsed_response['error'] ||
                  'Token refresh failed'
      raise RefreshTokenError, error_msg
    end

    response.parsed_response
  end

  # 将 token 数据标准化为统一格式
  def normalize_token_data(raw_token_data)
    expires_at = if raw_token_data['expires_in'].present?
                   Time.current.to_i + raw_token_data['expires_in'].to_i
                 elsif raw_token_data['expires_at'].present?
                   raw_token_data['expires_at'].to_i
                 else
                   0
                 end

    {
      'access_token' => raw_token_data['access_token'],
      'refresh_token' => raw_token_data['refresh_token'],
      'token_type' => raw_token_data['token_type'] || 'Bearer',
      'expires_at' => expires_at,
      'scope' => raw_token_data['scope']
    }.compact
  end
end
