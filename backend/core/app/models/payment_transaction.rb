# frozen_string_literal: true

# 交易流水记录
# 记录所有支付/退款交易的详细信息
class PaymentTransaction < ApplicationRecord
  include EnumTranslatable

  # 交易类型
  enum :transaction_type, {
    pay: 0,     # 支付
    refund: 1   # 退款
  }, prefix: true

  # 支付方式
  enum :payment_method, {
    lm: 0,  # 禄鸣
    wx: 1   # 微信
  }, prefix: true

  # 交易状态
  enum :status, {
    pending: 0,   # 待处理
    success: 1,   # 成功
    failed: 2     # 失败
  }, prefix: true

  # 枚举翻译
  translates_enum :transaction_type, :payment_method, :status

  # 关联
  belongs_to :order, primary_key: :order_no, foreign_key: :order_no, optional: true
  belongs_to :operator, polymorphic: true, optional: true

  # 验证
  validates :order_no, presence: true
  validates :transaction_no, presence: true, uniqueness: true
  validates :transaction_type, presence: true
  validates :payment_method, presence: true
  validates :amount_cents, presence: true, numericality: { greater_than: 0 }
  validates :request_id, presence: true

  # 回调
  before_validation :generate_transaction_no, on: :create
  before_validation :generate_request_id, on: :create

  # Scopes
  scope :by_order, ->(order_no) { where(order_no: order_no) }
  scope :pays, -> { where(transaction_type: :pay) }
  scope :refunds, -> { where(transaction_type: :refund) }
  scope :successful, -> { where(status: :success) }
  scope :recent, -> { order(created_at: :desc) }

  # 金额（元）
  def amount
    amount_cents / 100.0
  end

  def amount=(value)
    self.amount_cents = (value.to_d * 100).to_i
  end

  # 标记成功
  def mark_success!
    update!(status: :success)
  end

  # 标记失败
  def mark_failed!(error_message:)
    update!(
      status: :failed,
      error_message: error_message
    )
  end

  private

  def generate_transaction_no
    return if transaction_no.present?

    prefix = transaction_type == 'refund' ? 'RF' : 'TX'
    self.transaction_no = SerialNo.generate(prefix)
  end

  def generate_request_id
    return if request_id.present?

    self.request_id = RequestStore.store[:request_id] || SecureRandom.uuid
  end
end
