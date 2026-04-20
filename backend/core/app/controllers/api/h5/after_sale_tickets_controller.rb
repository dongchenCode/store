# frozen_string_literal: true

module Api
  module H5
    class AfterSaleTicketsController < BaseController
      # GET /api/h5/after_sale_tickets
      def index
        @tickets = current_user.after_sale_tickets
                               .includes(:order)
                               .order(created_at: :desc)

        # 状态筛选
        if params[:status].present?
          @tickets = @tickets.where(status: params[:status])
        end

        # 分页
        @tickets = @tickets.page(pagination_params[:page]).per(pagination_params[:per_page])

        render 'api/h5/after_sale_tickets/index'
      end

      # GET /api/h5/after_sale_tickets/:ticket_no
      def show
        @ticket = current_user.after_sale_tickets
                              .includes(:order, :logs)
                              .find_by!(ticket_no: params[:id])

        render 'api/h5/after_sale_tickets/show'
      end

      # POST /api/h5/after_sale_tickets
      # 用户发起售后工单
      def create
        order = current_user.orders.find_by(order_no: params[:order_no])

        unless order
          render_error(message: '订单不存在', status: :not_found)
          return
        end

        # 检查订单状态（只有已支付、已发货、已收货、已完成的订单可以申请售后）
        unless %w[paid shipped received completed].include?(order.status)
          render_error(message: '该订单状态不支持申请售后', status: :unprocessable_content)
          return
        end

        # 检查订单完成时间是否超过 15 天
        if order.status == 'completed' && order.completed_at.present?
          days_since_completed = (Time.current - order.completed_at) / 1.day
          if days_since_completed > 15
            render_error(message: '订单已完成超过15天，无法申请售后', status: :unprocessable_content)
            return
          end
        end

        # 检查订单是否有进行中的工单
        if order.has_active_ticket?
          render_error(message: '该订单已有进行中的售后申请', status: :unprocessable_content)
          return
        end

        @ticket = AfterSaleTicket.new(
          order: order,
          merchant: order.merchant,
          user: current_user,
          initiator_type: 'user',
          initiator_id: current_user.id,
          request_type: params[:request_type],
          description: params[:description],
          request_amount: params[:request_amount],
          images: params[:images] || []
        )

        if @ticket.save
          @ticket.add_log(
            operator_type: 'user',
            operator_id: current_user.id,
            action: 'created',
            content: "用户发起售后申请：#{@ticket.description}",
            images: @ticket.images
          )
          render 'api/h5/after_sale_tickets/show'
        else
          render_error(
            message: '提交售后申请失败',
            errors: @ticket.errors.full_messages,
            status: :unprocessable_content
          )
        end
      end

      # PUT /api/h5/after_sale_tickets/:id/cancel
      # 用户取消售后
      def cancel
        @ticket = current_user.after_sale_tickets.find_by!(ticket_no: params[:id])

        unless @ticket.pending? || @ticket.processing? || @ticket.pending_return?
          render_error(message: '当前状态不可取消', status: :unprocessable_content)
          return
        end

        @ticket.update!(status: :cancelled)
        @ticket.add_log(
          operator_type: 'user',
          operator_id: current_user.id,
          action: 'cancelled',
          content: '用户取消了售后申请'
        )

        render 'api/h5/after_sale_tickets/show'
      end

      # PUT /api/h5/after_sale_tickets/:id/submit_return
      # 用户提交退货物流信息
      def submit_return
        @ticket = current_user.after_sale_tickets.find_by!(ticket_no: params[:id])

        unless @ticket.pending_return?
          render_error(message: '当前状态不可提交物流', status: :unprocessable_content)
          return
        end

        company_name = ExpressCompany.find_by(code: params[:shipping_company])&.name || params[:shipping_company]

        @ticket.transaction do
          @ticket.update!(
            status: :returned,
            returned_at: Time.current
          )

          @ticket.create_return_shipment!(
            shipping_company: params[:shipping_company],
            tracking_number: params[:tracking_number]
          )
        end

        @ticket.add_log(
          operator_type: 'user',
          operator_id: current_user.id,
          action: 'returned',
          content: "用户已寄回商品，快递公司：#{company_name}，快递单号：#{params[:tracking_number]}"
        )

        AfterSaleTrackingJob.perform_async(@ticket.id, 'return')

        render 'api/h5/after_sale_tickets/show'
      end
    end
  end
end
