# frozen_string_literal: true

class AfterSaleTicket < ApplicationRecord
  include EnumTranslatable

  belongs_to :order
  belongs_to :merchant
  belongs_to :user, primary_key: :user_no, foreign_key: :user_no

  # 物流信息
  has_many :after_sale_ticket_shipments, dependent: :destroy
  has_one :return_shipment, -> { where(shipping_type: 'return') },
          class_name: 'AfterSaleTicketShipment'
  has_one :exchange_shipment, -> { where(shipping_type: 'exchange') },
          class_name: 'AfterSaleTicketShipment'

  # 使用 ticket_no 关联日志，不用外键
  has_many :logs, ->(ticket) { where(ticket_no: ticket.ticket_no) },
           class_name: 'AfterSaleTicketLog',
           primary_key: :ticket_no,
           foreign_key: :ticket_no,
           dependent: :destroy

  # 诉求类型
  enum :request_type, {
    return_refund: 0,    # 退货退款
    exchange: 1,         # 换货
    refund_only: 2,      # 仅退款（未收货）
    reshipment: 3,       # 补发
    other: 4             # 其他
  }, prefix: :request

  # 工单状态
  enum :status, {
    pending: 0,          # 待处理
    processing: 1,       # 处理中
    pending_return: 2,   # 待退货（等待客户寄回）
    returned: 3,         # 已退货（客户已寄回）
    exchanged: 4,        # 已换货
    refunded: 5,         # 已退款
    closed: 6,           # 已完结
    cancelled: 7,        # 已取消
    rejected: 8          # 已拒绝
  }

  # 处理结果类型
  enum :resolution_type, {
    res_exchange: 0,       # 换货
    res_return_refund: 1,  # 退货退款
    res_refund_only: 2,    # 仅退款
    res_reshipment: 3,     # 补发
    res_reject: 4          # 拒绝
  }, prefix: true

  # 枚举翻译
  translates_enum :request_type, :status, :resolution_type

  # Validations
  validates :ticket_no, presence: true, uniqueness: true
  validates :request_type, presence: true
  validates :initiator_type, presence: true, inclusion: { in: %w[merchant admin user] }
  validates :handler_type, inclusion: { in: %w[merchant admin] }, allow_nil: true

  # Callbacks
  before_validation :generate_ticket_no, on: :create

  # Scopes
  scope :by_merchant, ->(merchant_id) { where(merchant_id: merchant_id) }
  scope :active, -> { where.not(status: %i[closed cancelled rejected]) }
  scope :newest, -> { order(created_at: :desc) }

  # ========== 发起人 ==========

  def initiator
    return nil if initiator_id.blank?

    case initiator_type
    when 'merchant'
      MerchantUser.find_by(id: initiator_id)
    when 'admin'
      AdminUser.find_by(id: initiator_id)
    when 'user'
      User.find_by(id: initiator_id)
    end
  end

  def initiator_name
    case initiator_type
    when 'user'
      initiator&.name || '用户'
    else
      initiator&.name || initiator_type
    end
  end

  # ========== 处理人 ==========

  def handler
    return nil if handler_id.blank?

    case handler_type
    when 'merchant'
      MerchantUser.find_by(id: handler_id)
    when 'admin'
      AdminUser.find_by(id: handler_id)
    end
  end

  def handler_name
    handler&.name || handler_type
  end

  # ========== 状态流转 ==========

  # 商户/管理员接受工单，开始处理
  def accept!(operator_type:, operator_id:, note: nil)
    raise '工单状态不正确' unless pending?

    transaction do
      update!(
        status: :processing,
        handler_type: operator_type,
        handler_id: operator_id,
        handled_at: Time.current
      )

      add_log(
        operator_type: operator_type,
        operator_id: operator_id,
        action: 'accepted',
        content: note || '已接受工单，开始处理'
      )
    end
  end

  # 同意退货退款，等待客户寄回
  def approve_return!(operator_type:, operator_id:, note: nil)
    raise '工单状态不正确' unless processing?

    transaction do
      update!(
        status: :pending_return,
        resolution_type: :res_return_refund
      )

      add_log(
        operator_type: operator_type,
        operator_id: operator_id,
        action: 'approved_return',
        content: note || '已同意退货，请寄回商品'
      )
    end
  end

  # 确认收到退货
  def confirm_return!(operator_type:, operator_id:, note: nil)
    raise '工单状态不正确' unless pending_return?

    transaction do
      update!(status: :returned)

      add_log(
        operator_type: operator_type,
        operator_id: operator_id,
        action: 'confirmed_return',
        content: note || '已确认收到退货商品'
      )
    end
  end

  # 执行退款
  def refund!(operator_type:, operator_id:, amount:, note: nil)
    raise '工单状态不正确' unless returned? || processing?

    transaction do
      update!(
        status: :refunded,
        resolution_type: :res_return_refund,
        refund_amount: amount
      )

      add_log(
        operator_type: operator_type,
        operator_id: operator_id,
        action: 'refunded',
        content: note || "已退款 ¥#{amount}",
        metadata: { refund_amount: amount.to_f }
      )

      # TODO: 调用实际退款接口
      process_refund(amount)
    end
  end

  # 仅退款（未收货情况）
  def refund_only!(operator_type:, operator_id:, amount:, note: nil)
    raise '工单状态不正确' unless processing?

    transaction do
      update!(
        status: :refunded,
        resolution_type: :res_refund_only,
        refund_amount: amount
      )

      add_log(
        operator_type: operator_type,
        operator_id: operator_id,
        action: 'refunded',
        content: note || "已退款 ¥#{amount}（仅退款）",
        metadata: { refund_amount: amount.to_f }
      )

      process_refund(amount)
    end
  end

  # 换货
  def exchange!(operator_type:, operator_id:, shipping_company:, tracking_number:, note: nil)
    raise '工单状态不正确' unless processing? || returned?

    company_name = ExpressCompany.find_by(code: shipping_company)&.name || shipping_company
    log_content = "已安排换货，快递公司：#{company_name}，快递单号：#{tracking_number}"
    log_content = "#{log_content}，备注：#{note}" if note.present?

    transaction do
      update!(
        status: :exchanged,
        resolution_type: :res_exchange,
        exchange_shipped_at: Time.current
      )

      create_exchange_shipment!(
        shipping_company: shipping_company,
        tracking_number: tracking_number
      )

      add_log(
        operator_type: operator_type,
        operator_id: operator_id,
        action: 'exchanged',
        content: log_content
      )
    end
  end

  # 补发
  def reship!(operator_type:, operator_id:, note: nil)
    raise '工单状态不正确' unless processing?

    transaction do
      update!(
        status: :closed,
        resolution_type: :res_reshipment,
        closed_at: Time.current
      )

      add_log(
        operator_type: operator_type,
        operator_id: operator_id,
        action: 'reshiped',
        content: note || '已安排补发'
      )
    end
  end

  # 拒绝工单
  def reject!(operator_type:, operator_id:, note:)
    raise '工单状态不正确' unless pending? || processing?

    transaction do
      update!(
        status: :rejected,
        resolution_type: :res_reject,
        resolution_note: note,
        closed_at: Time.current
      )

      add_log(
        operator_type: operator_type,
        operator_id: operator_id,
        action: 'rejected',
        content: note
      )
    end
  end

  # 完结工单
  def close!(operator_type:, operator_id:, note: nil)
    raise '工单状态不正确' if closed? || cancelled?

    transaction do
      update!(
        status: :closed,
        resolution_note: note || resolution_note,
        closed_at: Time.current
      )

      add_log(
        operator_type: operator_type,
        operator_id: operator_id,
        action: 'closed',
        content: note || '工单已完结'
      )
    end
  end

  # 取消工单（发起方取消）
  def cancel!(operator_type:, operator_id:, note: nil)
    raise '工单状态不正确' unless pending? || processing?

    transaction do
      update!(
        status: :cancelled,
        closed_at: Time.current
      )

      add_log(
        operator_type: operator_type,
        operator_id: operator_id,
        action: 'cancelled',
        content: note || '工单已取消'
      )
    end
  end

  # 添加备注/评论
  def add_comment!(operator_type:, operator_id:, content:, images: [])
    add_log(
      operator_type: operator_type,
      operator_id: operator_id,
      action: 'commented',
      content: content,
      images: images
    )
  end

  def add_log(operator_type:, operator_id:, action:, content: nil, images: [], metadata: {})
    AfterSaleTicketLog.create!(
      ticket_no: ticket_no,
      operator_type: operator_type,
      operator_id: operator_id,
      action: action,
      content: content,
      images: images,
      metadata: metadata
    )
  end

  private

  def generate_ticket_no
    # 使用 BSON::ObjectId 格式
    self.ticket_no ||= BSON::ObjectId.new.to_s
  end

  # 退款钩子方法
  def process_refund(amount)
    return unless order.payment_method == 'lm'

    service = LmPaymentService.new(order: order, merchant: merchant)
    unless service.refund(amount: amount, reason: "售后工单退款: #{ticket_no}")
      raise "退款失败: #{service.errors.join(', ')}"
    end
  end
end
