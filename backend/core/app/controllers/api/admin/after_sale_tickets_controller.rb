# frozen_string_literal: true

module Api
  module Admin
    class AfterSaleTicketsController < BaseController
      before_action :set_ticket, only: [:show, :accept, :approve_return, :confirm_return,
                                        :refund, :exchange, :reship, :reject, :close, :cancel, :comment, :refresh_tracking]

      # GET /api/admin/after_sale_tickets
      def index
        @tickets = AfterSaleTicket.all

        # 商户筛选
        @tickets = @tickets.where(merchant_id: params[:merchant_id]) if params[:merchant_id].present?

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
        @tickets = @tickets.includes(:order, :user, :merchant, :logs)
      end

      # GET /api/admin/after_sale_tickets/:id
      def show
        @logs = @ticket.logs.oldest
      end

      # POST /api/admin/after_sale_tickets
      # 管理员发起售后工单
      def create
        order = Order.find_by(id: params[:order_id])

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
          merchant: order.merchant,
          user: order.user,
          initiator_type: 'admin',
          initiator_id: current_admin.id,
          request_type: params[:request_type],
          description: params[:reason] || params[:description],
          request_amount: params[:request_amount],
          images: params[:images] || []
        )

        if @ticket.save
          @ticket.add_log(
            operator_type: 'admin',
            operator_id: current_admin.id,
            action: 'created',
            content: "管理员发起售后工单：#{@ticket.description}",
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

      # POST /api/admin/after_sale_tickets/:id/accept
      def accept
        @ticket.accept!(
          operator_type: 'admin',
          operator_id: current_admin.id,
          note: params[:note]
        )
        render :show
      rescue RuntimeError => e
        render_error(message: e.message, status: :unprocessable_content)
      end

      # POST /api/admin/after_sale_tickets/:id/approve_return
      def approve_return
        @ticket.approve_return!(
          operator_type: 'admin',
          operator_id: current_admin.id,
          note: params[:note]
        )
        render :show
      rescue RuntimeError => e
        render_error(message: e.message, status: :unprocessable_content)
      end

      # POST /api/admin/after_sale_tickets/:id/confirm_return
      def confirm_return
        @ticket.confirm_return!(
          operator_type: 'admin',
          operator_id: current_admin.id,
          note: params[:note]
        )
        render :show
      rescue RuntimeError => e
        render_error(message: e.message, status: :unprocessable_content)
      end

      # POST /api/admin/after_sale_tickets/:id/refund
      def refund
        amount = params[:amount].to_f

        if amount <= 0
          render_error(message: '退款金额必须大于0', status: :unprocessable_content)
          return
        end

        if @ticket.returned?
          @ticket.refund!(
            operator_type: 'admin',
            operator_id: current_admin.id,
            amount: amount,
            note: params[:note]
          )
        else
          @ticket.refund_only!(
            operator_type: 'admin',
            operator_id: current_admin.id,
            amount: amount,
            note: params[:note]
          )
        end
        render :show
      rescue RuntimeError => e
        render_error(message: e.message, status: :unprocessable_content)
      end

      # POST /api/admin/after_sale_tickets/:id/exchange
      def exchange
        if params[:shipping_company].blank? || params[:tracking_number].blank?
          render_error(message: '请填写物流公司和物流单号', status: :unprocessable_content)
          return
        end

        @ticket.exchange!(
          operator_type: 'admin',
          operator_id: current_admin.id,
          shipping_company: params[:shipping_company],
          tracking_number: params[:tracking_number],
          note: params[:note]
        )
        AfterSaleTrackingJob.perform_async(@ticket.id, 'exchange')
        render :show
      rescue RuntimeError => e
        render_error(message: e.message, status: :unprocessable_content)
      end

      # POST /api/admin/after_sale_tickets/:id/reship
      def reship
        @ticket.reship!(
          operator_type: 'admin',
          operator_id: current_admin.id,
          note: params[:note]
        )
        render :show
      rescue RuntimeError => e
        render_error(message: e.message, status: :unprocessable_content)
      end

      # POST /api/admin/after_sale_tickets/:id/refresh_tracking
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

      # POST /api/admin/after_sale_tickets/:id/reject
      def reject
        if params[:note].blank?
          render_error(message: '请填写拒绝原因', status: :unprocessable_content)
          return
        end

        @ticket.reject!(
          operator_type: 'admin',
          operator_id: current_admin.id,
          note: params[:note]
        )
        render :show
      rescue RuntimeError => e
        render_error(message: e.message, status: :unprocessable_content)
      end

      # POST /api/admin/after_sale_tickets/:id/close
      def close
        @ticket.close!(
          operator_type: 'admin',
          operator_id: current_admin.id,
          note: params[:note]
        )

        # 更新订单状态
        if params[:order_status] == 'completed'
          @ticket.order.complete!
        elsif params[:order_status] == 'cancelled'
          @ticket.order.cancel!
        end

        render :show
      rescue RuntimeError => e
        render_error(message: e.message, status: :unprocessable_content)
      end

      # POST /api/admin/after_sale_tickets/:id/cancel
      def cancel
        @ticket.cancel!(
          operator_type: 'admin',
          operator_id: current_admin.id,
          note: params[:note]
        )
        render :show
      rescue RuntimeError => e
        render_error(message: e.message, status: :unprocessable_content)
      end

      # POST /api/admin/after_sale_tickets/:id/comment
      def comment
        if params[:content].blank?
          render_error(message: '请填写备注内容', status: :unprocessable_content)
          return
        end

        @ticket.add_comment!(
          operator_type: 'admin',
          operator_id: current_admin.id,
          content: params[:content],
          images: params[:images] || []
        )
        render :show
      end

      private

      def set_ticket
        @ticket = AfterSaleTicket.find_by(ticket_no: params[:id])
        render_error(message: '工单不存在', status: :not_found) unless @ticket
      end

    end
  end
end
