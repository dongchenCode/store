# frozen_string_literal: true

module Api
  module Merchant
    class OrderShipmentsController < BaseController
      before_action :set_order
      before_action :set_shipment, only: [:update, :destroy, :tracking, :refresh]

      # GET /api/merchant/orders/:order_order_no/shipments
      # 获取订单的所有包裹
      def index
        @shipments = @order.order_shipments.recent
        render_success(data: { shipments: @shipments.map { |s| shipment_json(s) } })
      end

      # POST /api/merchant/orders/:order_order_no/shipments
      # 添加包裹（等同于发货）
      def create
        unless @order.can_ship?
          return render_error(
            message: 'Cannot add shipment',
            error: '只有已支付或已发货状态的订单可以添加包裹',
            status: :unprocessable_content
          )
        end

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
        @order.update!(shipping_type: :physical) unless @order.shipping_type_physical?

        shipment = @order.ship!(
          shipping_company: params[:shipping_company],
          shipping_no: params[:shipping_no],
          remark: params[:remark]
        )

        render_success(data: { shipment: shipment_json(shipment) }, message: '包裹添加成功')
      rescue ActiveRecord::RecordInvalid => e
        render_error(
          message: 'Create shipment failed',
          error: e.record.errors.full_messages.join(', '),
          status: :unprocessable_content
        )
      rescue RuntimeError => e
        render_error(
          message: 'Create shipment failed',
          error: e.message,
          status: :unprocessable_content
        )
      end

      # PATCH /api/merchant/orders/:order_order_no/shipments/:id
      # 更新包裹信息
      def update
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

        @shipment.update!(
          shipping_company: params[:shipping_company],
          shipping_no: params[:shipping_no],
          remark: params[:remark]
        )

        # 重新查询物流信息
        Kuaidi100TrackingJob.perform_async(@shipment.id)

        render_success(data: { shipment: shipment_json(@shipment) }, message: '包裹信息已更新')
      rescue ActiveRecord::RecordInvalid => e
        render_error(
          message: 'Update shipment failed',
          error: e.record.errors.full_messages.join(', '),
          status: :unprocessable_content
        )
      end

      # DELETE /api/merchant/orders/:order_order_no/shipments/:id
      # 删除包裹
      def destroy
        @shipment.destroy!

        # 如果删除后没有包裹了，可能需要更新订单状态
        if @order.order_shipments.empty? && @order.shipped?
          @order.update!(status: :paid, shipped_at: nil)
        end

        render_success(message: '包裹已删除')
      end

      # GET /api/merchant/orders/:order_order_no/shipments/:id/tracking
      # 查询单个包裹物流
      def tracking
        render_success(data: {
          shipment: shipment_json(@shipment),
          tracking_data: @shipment.tracking_data
        })
      end

      # POST /api/merchant/orders/:order_order_no/shipments/:id/refresh
      # 刷新物流信息
      def refresh
        Kuaidi100TrackingJob.perform_async(@shipment.id)
        render_success(message: '已提交刷新请求，请稍后查看')
      end

      private

      def set_order
        @order = current_merchant.orders.find_by!(order_no: params[:order_order_no])
      rescue ActiveRecord::RecordNotFound
        render_error(message: 'Order not found', status: :not_found)
      end

      def set_shipment
        @shipment = @order.order_shipments.find(params[:id])
      rescue ActiveRecord::RecordNotFound
        render_error(message: 'Shipment not found', status: :not_found)
      end

      def shipment_json(shipment)
        {
          id: shipment.id,
          shipping_company: shipment.shipping_company,
          shipping_company_name: shipment.shipping_company_name,
          shipping_no: shipment.shipping_no,
          status: shipment.status,
          status_text: shipment.status_text,
          remark: shipment.remark,
          shipped_at: shipment.shipped_at,
          signed_at: shipment.signed_at,
          tracking_data: shipment.tracking_data,
          created_at: shipment.created_at
        }
      end
    end
  end
end
