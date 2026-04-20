# frozen_string_literal: true

class AfterSaleTicketLog < ApplicationRecord
  # 使用 ticket_no 关联工单，不用外键
  belongs_to :after_sale_ticket, primary_key: :ticket_no, foreign_key: :ticket_no, optional: true

  # 操作类型
  ACTIONS = %w[
    created
    accepted
    approved_return
    confirmed_return
    returned
    refunded
    exchanged
    reshiped
    rejected
    closed
    cancelled
    commented
  ].freeze

  # Validations
  validates :ticket_no, presence: true
  validates :operator_type, presence: true, inclusion: { in: %w[merchant admin system user] }
  validates :action, presence: true, inclusion: { in: ACTIONS }

  # Scopes
  scope :by_ticket, ->(ticket_no) { where(ticket_no: ticket_no) }
  scope :newest, -> { order(created_at: :desc) }
  scope :oldest, -> { order(created_at: :asc) }

  # 操作人
  def operator
    return nil if operator_id.blank?

    case operator_type
    when 'merchant'
      MerchantUser.find_by(id: operator_id)
    when 'admin'
      AdminUser.find_by(id: operator_id)
    when 'user'
      User.find_by(id: operator_id)
    else
      nil
    end
  end

  def operator_name
    case operator_type
    when 'system'
      '系统'
    when 'user'
      '用户'
    else
      operator&.name || operator_type
    end
  end

  # 操作描述
  def action_text
    I18n.t("enums.after_sale_ticket_log.action.#{action}", default: action)
  end
end
