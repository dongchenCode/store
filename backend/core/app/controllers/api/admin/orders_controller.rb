# frozen_string_literal: true

module Api
  module Admin
    class OrdersController < BaseController
      before_action :set_order, only: [:show, :ship, :complete, :cancel, :update_status, :clear_shipping, :logistics]

      # GET /api/admin/orders
      def index
        @orders = Order.includes(:user, :merchant, :admin_user, :order_items)

        # 状态筛选
        @orders = @orders.where(status: params[:status]) if params[:status].present?

        # 商户筛选
        @orders = @orders.where(merchant_id: params[:merchant_id]) if params[:merchant_id].present?

        # 用户筛选
        @orders = @orders.where(user_id: params[:user_id]) if params[:user_id].present?

        # 订单号搜索
        @orders = @orders.where('order_no ILIKE ?', "%#{params[:order_no]}%") if params[:order_no].present?

        # 分页
        @orders = @orders.order(created_at: :desc).page(pagination_params[:page]).per(pagination_params[:per_page])

        render 'api/admin/orders/index'
      end

      # GET /api/admin/orders/:order_no
      def show
        render 'api/admin/orders/show'
      end

      # POST /api/admin/orders/:id/ship
      # 发货（添加包裹）
      def ship
        unless @order.can_ship?
          return render_error(
            message: 'Cannot ship order',
            error: '只有已支付或已发货状态的订单可以发货',
            status: :unprocessable_content
          )
        end

        # 虚拟发货
        shipping_type = params[:shipping_type] || @order.shipping_type
        if shipping_type.to_s == 'virtual'
          @order.shipping_type = :virtual if params[:shipping_type].present?
          @order.virtual_ship!
          return render 'api/admin/orders/show'
        end

        # 实物发货必须填写物流信息
        if params[:shipping_company].blank?
          return render_error(
            message: 'Validation failed',
            error: '请填写物流公司',
            status: :unprocessable_content
          )
        end
        if params[:shipping_no].blank?
          return render_error(
            message: 'Validation failed',
            error: '请填写物流单号',
            status: :unprocessable_content
          )
        end

        # 确保是实物发货类型
        @order.update!(shipping_type: :physical) if params[:shipping_type].present?

        # 添加包裹
        @order.ship!(
          shipping_company: params[:shipping_company],
          shipping_no: params[:shipping_no],
          remark: params[:remark]
        )

        render 'api/admin/orders/show'
      rescue ActiveRecord::RecordInvalid => e
        render_error(
          message: 'Ship failed',
          error: e.record.errors.full_messages.join(', '),
          status: :unprocessable_content
        )
      rescue RuntimeError => e
        render_error(
          message: 'Ship failed',
          error: e.message,
          status: :unprocessable_content
        )
      end

      # POST /api/admin/orders/:id/complete
      def complete
        unless @order.can_complete?
          return render_error(
            message: 'Cannot complete order',
            error: "Order status is #{@order.status}",
            status: :unprocessable_content
          )
        end

        @order.complete!
        render 'api/admin/orders/show'
      end

      # POST /api/admin/orders/:id/receive
      def receive
        unless @order.can_receive?
          return render_error(
            message: 'Cannot receive order',
            error: "Order status is #{@order.status}",
            status: :unprocessable_content
          )
        end

        @order.receive!
        render 'api/admin/orders/show'
      end

      # POST /api/admin/orders/:id/cancel
      def cancel
        unless @order.can_cancel?
          return render_error(
            message: 'Cannot cancel order',
            error: "Order status is #{@order.status}",
            status: :unprocessable_content
          )
        end

        @order.cancel!
        render 'api/admin/orders/show'
      end

      # PATCH /api/admin/orders/:id/update_status
      # 管理员手动修改订单状态
      def update_status
        new_status = params[:status]

        unless Order.statuses.keys.include?(new_status)
          return render_error(
            message: 'Invalid status',
            error: "Status #{new_status} is not valid",
            status: :unprocessable_content
          )
        end

        # 更新状态和相关时间字段
        updates = { status: new_status }

        case new_status
        when 'shipped'
          updates[:shipped_at] = Time.current unless @order.shipped_at
          updates[:shipping_type] = params[:shipping_type] if params[:shipping_type].present?
          updates[:shipping_company] = params[:shipping_company] if params[:shipping_company].present?
          updates[:shipping_no] = params[:shipping_no] if params[:shipping_no].present?
        when 'completed'
          updates[:completed_at] = Time.current unless @order.completed_at
        when 'cancelled'
          updates[:cancelled_at] = Time.current unless @order.cancelled_at
        when 'received'
          updates[:received_at] = Time.current unless @order.received_at
        end

        @order.update!(updates)
        render 'api/admin/orders/show'
      rescue RuntimeError => e
        render_error(
          message: 'Update status failed',
          error: e.message,
          status: :unprocessable_content
        )
      end

      # DELETE /api/admin/orders/:id/clear_shipping
      # 清空发货信息
      def clear_shipping
        unless %w[paid shipped].include?(@order.status)
          return render_error(
            message: 'Cannot clear shipping info',
            error: '只有待发货或已发货状态的订单可以清空发货信息',
            status: :unprocessable_content
          )
        end

        # 删除所有包裹记录
        @order.order_shipments.destroy_all
        @order.update!(
          shipping_type: 'physical',
          shipped_at: nil,
          status: 'paid'
        )
        render 'api/admin/orders/show'
      rescue RuntimeError => e
        render_error(
          message: 'Clear shipping failed',
          error: e.message,
          status: :unprocessable_content
        )
      end

      # GET /api/admin/orders/:order_no/logistics
      # 查询订单物流信息（所有包裹）
      def logistics
        shipments = @order.order_shipments.recent

        if shipments.empty?
          return render_error(
            message: '无物流信息',
            error: '该订单暂无物流信息',
            status: :not_found
          )
        end

        render_success(data: {
          shipments_status: @order.shipments_status_summary,
          shipments: shipments.map do |s|
            {
              id: s.id,
              shipping_company: s.shipping_company,
              shipping_company_name: s.shipping_company_name,
              shipping_no: s.shipping_no,
              status: s.status,
              status_text: s.status_text,
              remark: s.remark,
              shipped_at: s.shipped_at,
              signed_at: s.signed_at,
              tracking_data: s.tracking_data
            }
          end
        })
      end

      private

      def set_order
        @order = Order.includes(:user, :merchant, :admin_user, :order_items).find_by!(order_no: params[:order_no])
      rescue ActiveRecord::RecordNotFound
        render_error(
          message: 'Not found',
          error: 'Order not found',
          status: :not_found
        )
      end

      def ship_params
        params.permit(:shipping_type, :shipping_company, :shipping_no)
      end
    end
  end
end
