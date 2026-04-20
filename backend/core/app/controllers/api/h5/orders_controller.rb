# frozen_string_literal: true

module Api
  module H5
    class OrdersController < BaseController
      # GET /api/h5/orders
      def index
        @orders = current_user.orders.includes(:order_items, :after_sale_tickets).order(created_at: :desc)

        # 状态筛选
        if params[:status].present?
          @orders = @orders.where(status: params[:status])
        end

        # 分页
        @orders = @orders.page(pagination_params[:page]).per(pagination_params[:per_page])

        render 'api/h5/orders/index'
      end

      # GET /api/h5/orders/:order_no
      def show
        @order = current_user.orders.includes(:order_items).find_by!(order_no: params[:id])

        render 'api/h5/orders/show'
      end

      # POST /api/h5/orders
      # 从购物车创建订单
      # 每个购物车商品已自带会场信息（venue_no），下单时会重新校验会场有效性
      # params:
      #   - cart_item_ids: 购物车商品ID数组
      #   - address_id: 收货地址ID
      #   - user_coupon_id: 用户优惠券ID（可选）
      #   - remark: 订单备注（可选）
      def create
        address = current_user.addresses.find(params[:address_id])
        cart_item_ids = params[:cart_item_ids] || []

        if cart_item_ids.empty?
          return render_error(message: '请选择商品')
        end

        service = OrderCreationService.new(
          user: current_user,
          merchant: current_merchant,
          cart_item_ids: cart_item_ids,
          address: address,
          user_coupon_id: params[:user_coupon_id],
          remark: params[:remark]
        )

        @order = service.create

        if @order
          render 'api/h5/orders/create'
        else
          render_error(message: service.errors.first || '订单创建失败')
        end
      rescue ActiveRecord::RecordNotFound
        render_error(message: '地址不存在', status: :not_found)
      end

      # PUT /api/h5/orders/:order_no/receive
      def receive
        @order = current_user.orders.find_by!(order_no: params[:id])

        unless @order.shipped?
          return render_error(message: '订单状态不正确')
        end

        @order.update!(status: :received, received_at: Time.current)

        # Renders receive.json.jbuilder
      end

      # PUT /api/h5/orders/:order_no/cancel
      def cancel
        @order = current_user.orders.find_by!(order_no: params[:id])

        unless @order.can_cancel?
          return render_error(message: '订单状态不正确，无法取消')
        end

        @order.cancel!

        # Renders cancel.json.jbuilder
      end

      # POST /api/h5/orders/:order_no/pay
      # 禄鸣支付
      def pay
        @order = current_user.orders.find_by!(order_no: params[:id])

        service = LmPaymentService.new(order: @order, merchant: current_merchant)

        if service.pay(password: params[:password])
          render 'api/h5/orders/pay'
        else
          render_error(message: service.errors.first || '支付失败')
        end
      end
    end
  end
end
