# frozen_string_literal: true

# 嵌入 Token 服务
# 用于生成和验证商户嵌入的一次性 token
class EmbedTokenService
  TOKEN_PREFIX = 'embed_token:'
  TOKEN_EXPIRY = 5.minutes

  class << self
    # 生成嵌入 token
    # @param merchant_code [String] 商户代码
    # @param user_no [String] 商户用户唯一标识
    # @param user_name [String] 用户名称（可选）
    # @param phone [String] 用户手机号
    # @return [String] 嵌入 token
    def generate(merchant_code:, user_no:, phone:, user_name: nil)
      token = SecureRandom.urlsafe_base64(32)

      data = {
        merchant_code: merchant_code,
        user_no: user_no,
        user_name: user_name,
        phone: phone,
        created_at: Time.current.to_i
      }

      cache_key = "#{TOKEN_PREFIX}#{token}"
      Rails.cache.write(cache_key, data.to_json, expires_in: TOKEN_EXPIRY)

      token
    end

    # 消费嵌入 token（一次性使用）
    # @param token [String] 嵌入 token
    # @return [Hash, nil] token 数据，无效则返回 nil
    def consume(token)
      return nil if token.blank?

      cache_key = "#{TOKEN_PREFIX}#{token}"
      data_json = Rails.cache.read(cache_key)

      return nil unless data_json

      # 删除 token（一次性使用）
      Rails.cache.delete(cache_key)

      begin
        data = JSON.parse(data_json, symbolize_names: true)
        data
      rescue JSON::ParserError
        nil
      end
    end

    # 验证 token 是否有效（不消费）
    # @param token [String] 嵌入 token
    # @return [Boolean]
    def valid?(token)
      return false if token.blank?

      cache_key = "#{TOKEN_PREFIX}#{token}"
      Rails.cache.exist?(cache_key)
    end
  end
end
