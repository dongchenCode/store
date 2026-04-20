# frozen_string_literal: true

module Api
  module Merchant
    class OrdersController < BaseController
      before_action :set_order, only: [:show, :ship, :clear_shipping, :complete, :logistics]

      # GET /api/merchant/orders
      def index
        @orders = Order.includes(:user, :admin_user, :order_items, :after_sale_tickets)
                       .where(merchant_id: current_merchant.id)

        # 状态筛选
        @orders = @orders.where(status: params[:status]) if params[:status].present?

        # 订单号搜索
        @orders = @orders.where('order_no ILIKE ?', "%#{params[:order_no]}%") if params[:order_no].present?

        # 分页
        @orders = @orders.order(created_at: :desc).page(pagination_params[:page]).per(pagination_params[:per_page])

        render 'api/merchant/orders/index'
      end

      # GET /api/merchant/orders/:order_no
      def show
        render 'api/merchant/orders/show'
      end

      # POST /api/merchant/orders/:id/ship
      # 发货（添加包裹）
      def ship
        unless @order.can_ship?
          return render_error(
            message: 'Cannot ship order',
            error: '只有已支付或已发货状态的订单可以发货',
            status: :unprocessable_content
          )
        end

        # 确定发货类型
        shipping_type = params[:shipping_type].presence || @order.shipping_type.to_s

        # 虚拟发货
        if shipping_type == 'virtual'
          @order.shipping_type = :virtual if params[:shipping_type].present?
          @order.virtual_ship!
          return render 'api/merchant/orders/show'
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

        # 更新发货类型（如果提供了）
        @order.update!(shipping_type: :physical) if params[:shipping_type].present?

        # 添加包裹
        @order.ship!(
          shipping_company: params[:shipping_company],
          shipping_no: params[:shipping_no],
          remark: params[:remark]
        )

        render 'api/merchant/orders/show'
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

      # POST /api/merchant/orders/:id/complete
      def complete
        @order.complete_by_merchant!
        render 'api/merchant/orders/show'
      rescue RuntimeError => e
        render_error(
          message: 'Cannot complete order',
          error: e.message,
          status: :unprocessable_content
        )
      end

      # GET /api/merchant/orders/:order_no/logistics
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

      # POST /api/merchant/orders/:id/receive
      def receive
        unless @order.can_receive?
          return render_error(
            message: 'Cannot receive order',
            error: "Order status is #{@order.status}",
            status: :unprocessable_content
          )
        end

        @order.receive!
        render 'api/merchant/orders/show'
      end

      # DELETE /api/merchant/orders/:order_no/clear_shipping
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

        render 'api/merchant/orders/show'
      rescue RuntimeError => e
        render_error(
          message: 'Clear shipping failed',
          error: e.message,
          status: :unprocessable_content
        )
      end

      # GET /api/merchant/orders/export_fields
      def export_fields
        custom_fields = current_merchant.custom_fields || []
        fields = OrderExportService.available_fields(custom_fields)
        groupable_fields = OrderExportService.groupable_fields(custom_fields)
        render_success(data: { fields: fields, groupable_fields: groupable_fields })
      end

      # POST /api/merchant/orders/export
      def export
        # 构建查询
        orders = Order.includes(:user, :admin_user, :order_items)
                      .where(merchant_id: current_merchant.id)

        # 状态筛选
        orders = orders.where(status: params[:status]) if params[:status].present?

        # 订单号搜索
        orders = orders.where('order_no ILIKE ?', "%#{params[:order_no]}%") if params[:order_no].present?

        # 时间范围筛选
        if params[:start_date].present?
          orders = orders.where('created_at >= ?', Time.zone.parse(params[:start_date]).beginning_of_day)
        end
        if params[:end_date].present?
          orders = orders.where('created_at <= ?', Time.zone.parse(params[:end_date]).end_of_day)
        end

        orders = orders.order(created_at: :desc)

        # 导出字段（必须提供）
        export_fields = params[:fields]
        if export_fields.blank?
          return render_error(
            message: 'Validation failed',
            error: '请选择导出字段',
            status: :unprocessable_content
          )
        end

        # 归类字段（可选）
        group_by_fields = params[:group_by] || []

        # 获取商户自定义字段定义
        custom_field_definitions = current_merchant.custom_fields || []

        # 生成 Excel
        service = OrderExportService.new(
          orders: orders,
          fields: export_fields,
          group_by_fields: group_by_fields,
          custom_field_definitions: custom_field_definitions
        )

        xlsx_data = service.generate_xlsx
        filename = "orders_#{Time.current.strftime('%Y%m%d_%H%M%S')}.xlsx"

        send_data xlsx_data,
                  type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                  filename: filename,
                  disposition: 'attachment'
      end

      # POST /api/merchant/orders/import_shipping
      def import_shipping
        unless params[:file].present? && params[:file].respond_to?(:original_filename)
          return render_error(
            message: 'Validation failed',
            error: '请上传有效的文件',
            status: :unprocessable_content
          )
        end

        service = OrderImportService.new(
          file: params[:file],
          merchant: current_merchant
        )

        results = service.import!

        render_success(
          data: {
            total: results[:total],
            success: results[:success],
            failed: results[:failed],
            errors: results[:errors].first(50)  # 只返回前50条错误
          },
          message: "导入完成：成功 #{results[:success]} 条，失败 #{results[:failed]} 条"
        )
      end

      # GET /api/merchant/orders/import_template
      def import_template
        package = Axlsx::Package.new
        workbook = package.workbook

        workbook.add_worksheet(name: '发货导入模板') do |sheet|
          header_style = sheet.styles.add_style(
            bg_color: '4472C4',
            fg_color: 'FFFFFF',
            b: true,
            alignment: { horizontal: :center, vertical: :center }
          )

          # 表头
          sheet.add_row ['订单号', '发货类型', '物流公司', '物流单号', '备注'], style: header_style

          # 示例数据
          sheet.add_row ['65abc123def456', '实物发货', '顺丰速运', 'SF1234567890', '包裹1']
          sheet.add_row ['65abc789ghi012', '虚拟发货', '', '', '']

          # 设置列宽
          sheet.column_widths 25, 15, 20, 25, 20
        end

        xlsx_data = package.to_stream.read

        send_data xlsx_data,
                  type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                  filename: 'shipping_import_template.xlsx',
                  disposition: 'attachment'
      end

      private

      def set_order
        @order = Order.includes(:user, :admin_user, :order_items)
                      .where(merchant_id: current_merchant.id)
                      .find_by!(order_no: params[:order_no])
      rescue ActiveRecord::RecordNotFound
        render_error(
          message: 'Not found',
          error: 'Order not found',
          status: :not_found
        )
      end
    end
  end
end
