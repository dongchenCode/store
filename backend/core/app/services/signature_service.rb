class SignatureService
  SIGNATURE_EXPIRY = 300 # 5分钟有效期

  def self.generate_signature(params, merchant_key, sign_order)
    sign_string = sign_order.map { |key| "#{key}=#{CGI.escape(params[key].to_s)}" }.join('&')
    digest = OpenSSL::Digest.new('sha256')
    hmac = OpenSSL::HMAC.digest(digest, merchant_key, sign_string)
    hmac.unpack1('H*')
  end

  def self.verify_signature(params, merchant_key, sign_order, received_signature)
    # 1. 验证时间戳有效性
    timestamp = params['sign_timestamp'].to_i
    return false if (Time.now.to_i - timestamp).abs > SIGNATURE_EXPIRY

    # 2. 验证 nonce 唯一性（需要配合 Redis 等存储）
    nonce = params['sign_nonce']
    return false if nonce_used?(nonce)
    mark_nonce_used(nonce)

    # 3. 使用常量时间比较
    expected_signature = generate_signature(params, merchant_key, sign_order)
    ActiveSupport::SecurityUtils.secure_compare(expected_signature, received_signature)
  end

  private

  def self.nonce_used?(nonce)
    # 使用 Redis 检查 nonce 是否已使用
    Rails.cache.exist?("signature_nonce:#{nonce}")
  end

  def self.mark_nonce_used(nonce)
    # 存储 nonce，过期时间略大于签名有效期
    Rails.cache.write("signature_nonce:#{nonce}", true, expires_in: SIGNATURE_EXPIRY + 60)
  end
end
