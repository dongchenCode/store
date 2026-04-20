# frozen_string_literal: true

# 禄鸣支付服务
# 调用禄鸣扣款/退款接口
class LmPaymentService
  class Request < ::HTTPartyBase
    headers('Content-Type' => 'application/json')
  end

  SIGN_ORDERS = {
    pay: %w[merchant_id order_no user_no amount product_name product_title sign_type sign_timestamp sign_nonce].freeze,
    refund: %w[merchant_id order_no amount reason sign_type sign_timestamp sign_nonce].freeze
  }.freeze

  attr_reader :order, :merchant, :errors, :transaction

  def initialize(order:, merchant:)
    @order = order
    @merchant = merchant
    @errors = []
    @transaction = nil
  end

  # 支付
  # @param password [String] 6位支付密码
  def pay(password:)
    unless order.pending_payment?
      @errors << '订单状态不正确，无法支付'
      return false
    end

    if password.blank? || password.length != 6
      @errors << '请输入6位支付密码'
      return false
    end

    first_item = order.order_items.first
    product_snapshot = first_item&.product_snapshot || {}

    params = build_base_params.merge(
      'user_no' => order.user.uid,
      'amount' => cents(order.total_amount),
      'product_name' => product_snapshot['name'] || '商品',
      'product_title' => product_snapshot['title'] || '',
      'password' => password  # 不计入签名
    )

    # 创建交易记录
    @transaction = create_transaction(:pay, order.total_amount)

    call_api(:pay, params)

    # 更新交易记录为成功
    @transaction.mark_success!

    order.update!(
      status: :paid,
      paid_at: Time.current,
      payment_method: 'lm'
    )

    true
  rescue StandardError => e
    handle_error(e, '支付')
    false
  end

  # 退款
  def refund(amount:, reason: '用户申请退款')
    unless %w[paid shipped received].include?(order.status)
      @errors << '订单状态不正确，无法退款'
      return false
    end

    params = build_base_params.merge(
      'amount' => cents(amount),
      'reason' => reason
    )

    # 创建交易记录
    @transaction = create_transaction(:refund, amount, remark: reason)

    call_api(:refund, params)

    # 更新交易记录为成功
    @transaction.mark_success!

    true
  rescue StandardError => e
    handle_error(e, '退款')
    false
  end

  private

  def create_transaction(type, amount, remark: nil)
    PaymentTransaction.create!(
      order_no: order.order_no,
      transaction_type: type,
      payment_method: :lm,
      amount: amount,
      status: :pending,
      remark: remark
    )
  end

  def build_base_params
    {
      'merchant_id' => merchant.code,
      'order_no' => order.order_no,
      'sign_type' => 'HMAC-SHA256',
      'sign_timestamp' => Time.now.to_i.to_s,
      'sign_nonce' => SecureRandom.hex(16)
    }
  end

  def cents(amount)
    (amount.to_d * 100).to_i
  end

  def call_api(action, params)
    base_url = merchant.lm_payment_host
    raise '商户未配置禄鸣支付地址(lm_payment_host)' if base_url.blank?

    endpoints = {
      pay: "#{base_url}/api/common/deercal_store/pay_order",
      refund: "#{base_url}/api/common/deercal_store/refund_order"
    }
    url = endpoints[action]
    sign_order = SIGN_ORDERS[action]

    params['signature'] = SignatureService.generate_signature(params, merchant.secret_key, sign_order)

    response = Request.post(url, body: params.to_json, timeout: 30)
    body = parse_response(response)

    unless body['code'].to_s == '0'
      raise "禄鸣#{action == :pay ? '支付' : '退款'}失败: #{body['msg'] || '未知错误'}"
    end

    body
  end

  def parse_response(response)
    unless response.code.between?(200, 299)
      raise "HTTP 请求失败: #{response.code}"
    end

    JSON.parse(response.body)
  rescue JSON::ParserError
    raise '响应解析失败'
  end

  def handle_error(error, action)
    error_msg = error.message
    @errors << error_msg

    # 更新交易记录为失败
    @transaction&.mark_failed!(error_message: error_msg)
  end
end
