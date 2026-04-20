# frozen_string_literal: true

module Api
  module Merchant
    class AfterSaleTicketsController < BaseController
      before_action :set_ticket, only: [:show, :accept, :approve_return, :confirm_return,
                                        :refund, :exchange, :reship, :reject, :close, :cancel, :comment, :refresh_tracking]

      # GET /api/merchant/after_sale_tickets
      def index
        @tickets = AfterSaleTicket.by_merchant(current_merchant.id)

        # 状态筛选
        @tickets = @tickets.where(status: params[:status]) if params[:status].present?

        # 诉求类型筛选
        @tickets = @tickets.where(request_type: params[:request_type]) if params[:request_type].present?

        # 订单号搜索
        if params[:order_no].present?
          order_ids = Order.where('order_no LIKE ?', "%#{params[:order_no]}%").pluck(:id)
          @tickets = @tickets.where(order_id: order_ids)
        end

        # 工单号搜索
        @tickets = @tickets.where('ticket_no LIKE ?', "%#{params[:ticket_no]}%") if params[:ticket_no].present?

        # 排序
        @tickets = @tickets.newest

        # 分页
        @tickets = @tickets.page(pagination_params[:page]).per(pagination_params[:per_page])

        # 预加载
        @tickets = @tickets.includes(:order, :user, :logs)
      end

      # GET /api/merchant/after_sale_tickets/:id
      def show
        @logs = @ticket.logs.oldest
      end

      # POST /api/merchant/after_sale_tickets
      # 商户发起售后工单
      def create
        order = Order.find_by(id: params[:order_id], merchant_id: current_merchant.id)

        unless order
          render_error(message: '订单不存在', status: :not_found)
          return
        end

        # 检查订单是否有进行中的工单
        if order.has_active_ticket?
          render_error(message: '该订单已有进行中的工单，不可重复发起', status: :unprocessable_content)
          return
        end

        @ticket = AfterSaleTicket.new(
          order: order,
          merchant: current_merchant,
          user: order.user,
          initiator_type: 'merchant',
          initiator_id: current_merchant_user.id,
          request_type: params[:request_type],
          description: params[:reason] || params[:description],
          request_amount: params[:request_amount],
          images: params[:images] || []
        )

        if @ticket.save
          @ticket.add_log(
            operator_type: 'merchant',
            operator_id: current_merchant_user.id,
            action: 'created',
            content: "商户发起售后工单：#{@ticket.description}",
            images: @ticket.images
          )
          render :show
        else
          render_error(
            message: '创建工单失败',
            errors: @ticket.errors.full_messages,
            status: :unprocessable_content
          )
        end
      end

      # POST /api/merchant/after_sale_tickets/:id/accept
      # 接受工单
      def accept
        @ticket.accept!(
          operator_type: 'merchant',
          operator_id: current_merchant_user.id,
          note: params[:note]
        )
        render :show
      rescue RuntimeError => e
        render_error(message: e.message, status: :unprocessable_content)
      end

      # POST /api/merchant/after_sale_tickets/:id/approve_return
      # 同意退货
      def approve_return
        @ticket.approve_return!(
          operator_type: 'merchant',
          operator_id: current_merchant_user.id,
          note: params[:note]
        )
        render :show
      rescue RuntimeError => e
        render_error(message: e.message, status: :unprocessable_content)
      end

      # POST /api/merchant/after_sale_tickets/:id/confirm_return
      # 确认收到退货
      def confirm_return
        @ticket.confirm_return!(
          operator_type: 'merchant',
          operator_id: current_merchant_user.id,
          note: params[:note]
        )
        render :show
      rescue RuntimeError => e
        render_error(message: e.message, status: :unprocessable_content)
      end

      # POST /api/merchant/after_sale_tickets/:id/refund
      # 退款
      def refund
        amount = params[:amount].to_f

        if amount <= 0
          render_error(message: '退款金额必须大于0', status: :unprocessable_content)
          return
        end

        if @ticket.returned?
          @ticket.refund!(
            operator_type: 'merchant',
            operator_id: current_merchant_user.id,
            amount: amount,
            note: params[:note]
          )
        else
          @ticket.refund_only!(
            operator_type: 'merchant',
            operator_id: current_merchant_user.id,
            amount: amount,
            note: params[:note]
          )
        end
        render :show
      rescue RuntimeError => e
        render_error(message: e.message, status: :unprocessable_content)
      end

      # POST /api/merchant/after_sale_tickets/:id/exchange
      # 换货
      def exchange
        if params[:shipping_company].blank? || params[:tracking_number].blank?
          render_error(message: '请填写物流公司和物流单号', status: :unprocessable_content)
          return
        end

        @ticket.exchange!(
          operator_type: 'merchant',
          operator_id: current_merchant_user.id,
          shipping_company: params[:shipping_company],
          tracking_number: params[:tracking_number],
          note: params[:note]
        )
        AfterSaleTrackingJob.perform_async(@ticket.id, 'exchange')
        render :show
      rescue RuntimeError => e
        render_error(message: e.message, status: :unprocessable_content)
      end

      # POST /api/merchant/after_sale_tickets/:id/reship
      # 补发
      def reship
        @ticket.reship!(
          operator_type: 'merchant',
          operator_id: current_merchant_user.id,
          note: params[:note]
        )
        render :show
      rescue RuntimeError => e
        render_error(message: e.message, status: :unprocessable_content)
      end

      # POST /api/merchant/after_sale_tickets/:id/refresh_tracking
      # 刷新物流信息
      def refresh_tracking
        types = []
        types << 'return' if @ticket.return_shipment.present?
        types << 'exchange' if @ticket.exchange_shipment.present?

        if types.empty?
          render_error(message: '无物流信息可刷新', status: :unprocessable_content)
          return
        end

        types.each { |t| AfterSaleTrackingJob.perform_async(@ticket.id, t) }
        render_success(message: '已提交刷新请求，请稍后查看')
      end

      # POST /api/merchant/after_sale_tickets/:id/reject
      # 拒绝工单
      def reject
        if params[:note].blank?
          render_error(message: '请填写拒绝原因', status: :unprocessable_content)
          return
        end

        @ticket.reject!(
          operator_type: 'merchant',
          operator_id: current_merchant_user.id,
          note: params[:note]
        )
        render :show
      rescue RuntimeError => e
        render_error(message: e.message, status: :unprocessable_content)
      end

      # POST /api/merchant/after_sale_tickets/:id/close
      # 完结工单
      def close
        @ticket.close!(
          operator_type: 'merchant',
          operator_id: current_merchant_user.id,
          note: params[:note]
        )

        # 更新订单状态
        if params[:order_status] == 'completed'
          @ticket.order.complete_by_merchant!
        elsif params[:order_status] == 'cancelled'
          @ticket.order.cancel!
        end

        render :show
      rescue RuntimeError => e
        render_error(message: e.message, status: :unprocessable_content)
      end

      # POST /api/merchant/after_sale_tickets/:id/cancel
      # 取消工单
      def cancel
        @ticket.cancel!(
          operator_type: 'merchant',
          operator_id: current_merchant_user.id,
          note: params[:note]
        )
        render :show
      rescue RuntimeError => e
        render_error(message: e.message, status: :unprocessable_content)
      end

      # POST /api/merchant/after_sale_tickets/:id/comment
      # 添加备注
      def comment
        if params[:content].blank?
          render_error(message: '请填写备注内容', status: :unprocessable_content)
          return
        end

        @ticket.add_comment!(
          operator_type: 'merchant',
          operator_id: current_merchant_user.id,
          content: params[:content],
          images: params[:images] || []
        )
        render :show
      end

      private

      def set_ticket
        @ticket = AfterSaleTicket.find_by(ticket_no: params[:id], merchant_id: current_merchant.id)
        render_error(message: '工单不存在', status: :not_found) unless @ticket
      end

    end
  end
end
