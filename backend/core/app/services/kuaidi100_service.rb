# frozen_string_literal: true

# 快递100 API 服务
# 封装实时查询、订阅推送、智能识别单号等功能
class Kuaidi100Service
  BASE_URL = 'https://poll.kuaidi100.com'
  AUTO_URL = 'http://www.kuaidi100.com'

  # 高级物流状态映射 (resultv2=4)
  # 参考: https://api.kuaidi100.com/document/5f0ffb5ebc8da837cbd8aefc 1.6节
  STATE_MAP = {
    '1' => '揽收',
    '101' => '已下单',
    '102' => '待揽收',
    '103' => '已揽收',
    '0' => '在途',
    '1001' => '到达派件城市',
    '1002' => '运输中',
    '1003' => '转递',
    '5' => '派件',
    '501' => '投柜或驿站',
    '3' => '签收',
    '301' => '本人签收',
    '302' => '派件异常后签收',
    '303' => '代签收',
    '304' => '投柜或站签收',
    '6' => '退回',
    '4' => '退签',
    '401' => '已销单',
    '14' => '拒签',
    '7' => '转投',
    '2' => '疑难',
    '201' => '超时未签收',
    '202' => '超时未更新',
    '203' => '拒收',
    '204' => '派件异常',
    '205' => '柜或驿站超时未取',
    '206' => '无法联系',
    '207' => '超区',
    '208' => '滞留',
    '209' => '破损',
    '210' => '销单',
    '8' => '清关',
    '10' => '待清关',
    '11' => '清关中',
    '12' => '清关完成',
    '13' => '清关异常'
  }.freeze

  # 签收状态码（正常签收）
  SIGNED_STATES = %w[3 301 302 303 304].freeze

  # 异常状态码（疑难、退签、拒签、退回、清关异常）
  ABNORMAL_STATES = %w[2 201 202 203 204 205 206 207 208 209 210 4 401 14 6 13].freeze

  class << self
    # 实时查询快递信息
    # @param company_code [String] 快递公司编码
    # @param tracking_no [String] 快递单号
    # @param phone [String] 收寄件人电话（顺丰、中通必填）
    # @return [Hash] 查询结果
    def realtime_query(company_code:, tracking_no:, phone: nil)
      param = {
        com: company_code,
        num: tracking_no,
        resultv2: '4'
      }
      param[:phone] = phone if phone.present?

      param_json = param.to_json
      sign = generate_sign(param_json)

      response = HTTPartyBase.post(
        "#{BASE_URL}/poll/query.do",
        body: {
          customer: customer,
          sign: sign,
          param: param_json
        },
        headers: { 'Content-Type' => 'application/x-www-form-urlencoded' }
      )

      result = parse_response(response)

      # 如果查询失败，直接返回错误
      if result['returnCode'].present? && result['returnCode'] != '200'
        Rails.logger.warn "[Kuaidi100] 实时查询失败: #{result['message']} (code: #{result['returnCode']})"
        return { success: false, message: result['message'], code: result['returnCode'] }
      end

      {
        success: true,
        data: result,
        state: result['state'],
        state_text: STATE_MAP[result['state'].to_s] || '未知',
        ischeck: result['ischeck'] == '1'
      }
    end

    # 订阅快递信息推送
    # @param company_code [String] 快递公司编码
    # @param tracking_no [String] 快递单号
    # @param callback_url [String] 回调地址
    # @param phone [String] 收寄件人电话（顺丰、中通必填）
    # @param salt [String] 签名随机字符串
    # @return [Hash] 订阅结果
    def subscribe(company_code:, tracking_no:, callback_url:, phone: nil, salt: nil)
      param = {
        company: company_code,
        number: tracking_no,
        key: key,
        parameters: {
          callbackurl: callback_url,
          salt: salt || generate_salt,
          resultv2: '4'
        }
      }
      param[:parameters][:phone] = phone if phone.present?

      response = HTTPartyBase.post(
        "#{BASE_URL}/poll",
        body: {
          schema: 'json',
          param: param.to_json
        },
        headers: { 'Content-Type' => 'application/x-www-form-urlencoded' }
      )

      result = parse_response(response)

      success = result['result'] == true
      return_code = result['returnCode'].to_s

      unless success
        Rails.logger.warn "[Kuaidi100] 订阅失败: #{result['message']} (code: #{return_code})"
      end

      {
        success: success,
        message: result['message'],
        code: return_code,
        salt: param[:parameters][:salt]
      }
    end

    # 智能识别快递单号对应的快递公司
    # @param tracking_no [String] 快递单号
    # @return [Array<Hash>] 可能的快递公司列表
    def auto_detect_company(tracking_no:)
      response = HTTPartyBase.get(
        "#{AUTO_URL}/autonumber/auto",
        query: {
          num: tracking_no,
          key: key
        }
      )

      result = parse_response(response)

      # 错误返回格式为 { returnCode, message, result }
      if result.is_a?(Hash) && result['returnCode'].present?
        Rails.logger.warn "[Kuaidi100] 智能识别失败: #{result['message']}"
        return { success: false, message: result['message'], companies: [] }
      end

      # 成功返回格式为数组
      if result.is_a?(Array)
        companies = result.map do |item|
          {
            code: item['comCode'],
            name: item['name'],
            length: item['lengthPre']
          }
        end
        return { success: true, companies: companies }
      end

      { success: false, message: '识别失败', companies: [] }
    end

    # 验证推送签名
    # @param param_str [String] 推送的 param 字符串
    # @param sign [String] 推送的签名
    # @param salt [String] 订阅时使用的 salt
    # @return [Boolean] 签名是否正确
    def verify_push_sign(param_str:, sign:, salt:)
      expected = Digest::MD5.hexdigest("#{param_str}#{salt}").upcase
      ActiveSupport::SecurityUtils.secure_compare(expected, sign.to_s.upcase)
    end

    private

    def key
      Settings.kuaidi100.key
    end

    def customer
      Settings.kuaidi100.customer
    end

    # 生成签名: MD5(param + key + customer) 转大写
    def generate_sign(param_json)
      Digest::MD5.hexdigest("#{param_json}#{key}#{customer}").upcase
    end

    # 生成随机 salt
    def generate_salt
      SecureRandom.hex(16)
    end

    def parse_response(response)
      return {} unless response

      if response.parsed_response.is_a?(String)
        JSON.parse(response.parsed_response)
      else
        response.parsed_response || {}
      end
    rescue JSON::ParserError => e
      Rails.logger.error "[Kuaidi100] 解析响应失败: #{e.message}"
      {}
    end
  end
end
