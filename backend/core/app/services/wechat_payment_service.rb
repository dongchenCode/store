# frozen_string_literal: true

# 微信小程序支付服务
# 用于创建 JSAPI 支付订单，返回小程序调用 wx.requestPayment 所需的参数
#
# 错误处理：所有错误均抛出 WechatPaymentService::Error 异常
#
# 使用方式:
#   service = WechatPaymentService.new(order: order, merchant: merchant, user: user, app_key: 'jlh')
#   payment_params = service.create_prepay  # 成功返回参数，失败抛异常
#
# 回调处理:
#   WechatPaymentService.handle_notify(request.body.read)  # 成功返回订单，失败抛异常
#
class WechatPaymentService
  WECHAT_API_BASE = 'https://api.mch.weixin.qq.com'

  # 自定义异常类
  class Error < StandardError; end

  attr_reader :order, :merchant, :user, :app_key, :transaction

  def initialize(order:, merchant:, user:, app_key: WechatService::DEFAULT_APP_KEY)
    @order = order
    @merchant = merchant
    @user = user
    @app_key = app_key
    @transaction = nil
  end

  # 创建预支付订单
  # @return [Hash] 小程序调用 wx.requestPayment 所需的参数
  # @raise [WechatPaymentService::Error] 订单状态错误、配置缺失、用户未绑定微信等
  def create_prepay
    raise Error, '订单状态不正确，无法支付' unless order.pending_payment?

    config = wechat_pay_config
    raise Error, '微信支付配置不存在' unless config

    # 获取用户的 openid
    openid = user.wechat_openid
    raise Error, '用户未绑定微信账号' unless openid.present?

    # 创建交易记录
    @transaction = create_transaction

    # 构建请求参数
    params = build_prepay_params(config, openid)

    # 调用微信统一下单接口
    prepay_id = call_jsapi_prepay(config, params)

    # 生成小程序调用 requestPayment 的参数
    payment_params = build_payment_params(config, prepay_id)

    @transaction.update!(
      channel_transaction_no: prepay_id,
      remark: '预支付订单创建成功'
    )

    payment_params
  rescue Error => e
    @transaction&.mark_failed!(error_message: e.message)
    raise
  rescue StandardError => e
    Rails.logger.error "[WechatPaymentService] create_prepay exception: #{e.message}"
    raise Error, "预支付单创建失败"
  end

  # 处理微信支付回调
  # @param body [String] 原始请求体（JSON）
  # @return [Order] 更新后的订单
  # @raise [WechatPaymentService::Error] 回调数据格式错误、解密失败、订单不存在等
  def self.handle_notify(body)
    data = JSON.parse(body)

    # 解密 resource 字段获取订单信息
    resource = data['resource']
    raise Error, '回调数据格式错误' unless resource

    plaintext = decrypt_resource(resource)
    raise Error, '解密失败' unless plaintext

    order_data = JSON.parse(plaintext)
    order_no = order_data['out_trade_no']
    transaction_id = order_data['transaction_id']
    trade_state = order_data['trade_state']

    order = Order.find_by(order_no: order_no)
    raise Error, '订单不存在' unless order

    raise Error, "支付状态: #{trade_state}" unless trade_state == 'SUCCESS'

    # 更新订单状态
    if order.pending_payment?
      order.update!(
        status: :paid,
        paid_at: Time.current,
        payment_method: 'wechat'
      )

      # 更新交易记录
      order.payment_transactions.pays.status_pending.update_all(
        status: :success,
        channel_transaction_no: transaction_id
      )
    end

    order
  rescue JSON::ParserError => e
    Rails.logger.error "[WechatPaymentService] JSON parse error: #{e.message}"
    raise Error, 'JSON 解析错误'
  end

  private

  def wechat_pay_config
    Settings.wechat.pay&.send(app_key)
  rescue NoMethodError
    nil
  end

  def miniprogram_config
    Settings.wechat.miniprogram&.send(app_key)
  end

  def build_prepay_params(config, openid)
    first_item = order.order_items.first
    product_snapshot = first_item&.product_snapshot || {}
    description = product_snapshot['name'] || '商品购买'

    {
      appid: miniprogram_config.appid,
      mchid: config.mch_id,
      description: description.truncate(127),
      out_trade_no: order.order_no,
      notify_url: config.notify_url,
      amount: {
        total: cents(order.total_amount),
        currency: 'CNY'
      },
      payer: {
        openid: openid
      }
    }
  end

  # 调用 JSAPI 下单接口
  # @return [String] prepay_id
  # @raise [WechatPaymentService::Error] 调用失败
  def call_jsapi_prepay(config, params)
    url = "#{WECHAT_API_BASE}/v3/pay/transactions/jsapi"

    headers = build_authorization_header('POST', '/v3/pay/transactions/jsapi', params.to_json, config)

    response = HTTParty.post(
      url,
      body: params.to_json,
      headers: headers.merge('Content-Type' => 'application/json'),
      timeout: 30
    )

    body = JSON.parse(response.body)

    if response.code == 200 && body['prepay_id'].present?
      body['prepay_id']
    else
      error = body['message'] || body['code'] || '创建预支付订单失败'
      Rails.logger.error "[WechatPaymentService] prepay error: #{body}"
      raise Error, error
    end
  rescue Error
    raise
  rescue StandardError => e
    Rails.logger.error "[WechatPaymentService] prepay exception: #{e.message}"
    raise Error, "网络请求失败: #{e.message}"
  end

  # 构建小程序调用 wx.requestPayment 的参数
  def build_payment_params(config, prepay_id)
    appid = miniprogram_config.appid
    timestamp = Time.now.to_i.to_s
    nonce_str = SecureRandom.hex(16)
    package = "prepay_id=#{prepay_id}"

    # 签名串
    sign_str = "#{appid}\n#{timestamp}\n#{nonce_str}\n#{package}\n"
    pay_sign = sign_with_private_key(sign_str, config)

    {
      timeStamp: timestamp,
      nonceStr: nonce_str,
      package: package,
      signType: 'RSA',
      paySign: pay_sign
    }
  end

  # 构建 API V3 授权头
  def build_authorization_header(method, path, body, config)
    timestamp = Time.now.to_i.to_s
    nonce_str = SecureRandom.hex(16)

    # 构造签名串
    sign_str = "#{method}\n#{path}\n#{timestamp}\n#{nonce_str}\n#{body}\n"
    signature = sign_with_private_key(sign_str, config)

    # 构造 Authorization 头
    auth_str = "WECHATPAY2-SHA256-RSA2048 " \
               "mchid=\"#{config.mch_id}\"," \
               "nonce_str=\"#{nonce_str}\"," \
               "timestamp=\"#{timestamp}\"," \
               "serial_no=\"#{config.serial_no}\"," \
               "signature=\"#{signature}\""

    { 'Authorization' => auth_str }
  end

  # 使用商户私钥签名
  def sign_with_private_key(message, config)
    private_key = OpenSSL::PKey::RSA.new(config.private_key)
    signature = private_key.sign(OpenSSL::Digest.new('SHA256'), message)
    Base64.strict_encode64(signature)
  end

  # 解密回调资源
  # @return [String, nil] 解密后的明文
  def self.decrypt_resource(resource)
    config = Settings.wechat.pay.send(WechatService::DEFAULT_APP_KEY) rescue nil
    return nil unless config

    api_v3_key = config.api_v3_key
    return nil unless api_v3_key

    associated_data = resource['associated_data']
    nonce = resource['nonce']
    ciphertext = resource['ciphertext']

    # AES-256-GCM 解密
    decipher = OpenSSL::Cipher.new('aes-256-gcm')
    decipher.decrypt
    decipher.key = api_v3_key
    decipher.iv = nonce
    decipher.auth_data = associated_data || ''

    # ciphertext 是 base64 编码的
    encrypted = Base64.decode64(ciphertext)
    # 最后 16 字节是 auth_tag
    decipher.auth_tag = encrypted[-16..]
    encrypted_data = encrypted[0..-17]

    decipher.update(encrypted_data) + decipher.final
  rescue StandardError => e
    Rails.logger.error "[WechatPaymentService] decrypt_resource error: #{e.message}"
    nil
  end

  def create_transaction
    PaymentTransaction.create!(
      order_no: order.order_no,
      transaction_type: :pay,
      payment_method: :wx,
      amount: order.total_amount
    )
  end

  def cents(amount)
    (amount.to_d * 100).to_i
  end
end
