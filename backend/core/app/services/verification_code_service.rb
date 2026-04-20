class VerificationCodeService
  def self.verification_code!(mobile, scene)
    # 生成验证码
    code = Settings.fake_sms_code.presence || rand(100000..999999).to_s

    # 只有在没有配置伪验证码时才真正发送短信
    if Settings.fake_sms_code.blank?
      text = "您的验证码是 #{code}，有效期为 5 分钟。如非本人操作，请忽略本短信。"
      SmsService.send(mobile, text, tag: '禄鸣')
    end

    # 存储验证码
    store_code!(mobile, scene, code)

    nil
  end

  def self.cache_key(mobile, scene)
    "sms:verification_code:#{scene}:#{mobile}"
  end

  def self.store_code!(mobile, scene, code)
    key = cache_key(mobile, scene)
    Kredis.string(key, expires_in: 5.minutes).value = code
  end

  def self.verify_code?(mobile, scene, code)
    # 如果配置了假验证码，直接比对
    if Settings.fake_sms_code.present?
      return code.to_s == Settings.fake_sms_code.to_s
    end

    # 从 Redis 获取存储的验证码
    key = cache_key(mobile, scene)
    stored_code = Kredis.string(key).value
    stored_code == code
  end
end
