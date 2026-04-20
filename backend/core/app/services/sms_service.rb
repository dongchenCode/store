# frozen_string_literal: true

# 短信发送服务
class SmsService
  class Request < ::HTTPartyBase
    headers(
      'X-App-Id' => Settings.gearbox.app_id,
      'Content-Type' => 'application/json'
    )
  end

  def self.send(mobile, text, tag: nil)
    response = Request.post(
      "#{Settings.gearbox.host}/api/public/sms/send",
      body: {
        phone: mobile,
        message_content: text,
        platform: 'tfn',
        tag: '禄鸣'
      }.to_json,
      timeout: 10
    )

    unless response.success?
      raise "短信发送失败: #{response.code} - #{response.body}"
    end

    response
  end
end
