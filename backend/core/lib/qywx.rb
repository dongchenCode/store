class Qywx
  class << self
    def debug(message)
      key = '02c913ac-5e81-418c-919a-f8e36abde228'
      push(key, make_message(message))
    end

    def error(message)
      key = 'b9863f12-b9a9-40c0-88fc-63e9ecc7183a'
      push(key, make_message(message))
    end

    def make_message(message)
      <<~DOC
        - From: #{Settings.app_name} #{Settings.app_version}

        - Time: #{Time.zone.now.strftime('%Y-%m-%d %H:%M:%S')}

        - Request ID: #{RequestStore.store[:request_id] || "unknown"}

        #{message}
      DOC
    end

    def push(key, message, mobile = [])
      body = {
        msgtype: 'text',
        text: {
          content: message,
          mentioned_mobile_list: mobile
        }
      }
      url = "https://qyapi.weixin.qq.com/cgi-bin/webhook/send?key=#{key}"
      HTTPartyBase.post(url, body: body.to_json)
    end
  end
end
