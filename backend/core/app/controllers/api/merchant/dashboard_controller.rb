# frozen_string_literal: true

module Api
  module Merchant
    class DashboardController < BaseController
      # GET /api/merchant/dashboard
      def show
        # 统计数据
        @stats = {
          total_products: ::Product.by_merchant(current_merchant.id).count,
          active_products: ::Product.by_merchant(current_merchant.id).active.count,
          pending_shipment_orders: current_merchant.orders.where(status: 'paid').count,
          total_customers: current_merchant.merchant_customers.count,
          total_orders: current_merchant.orders.count,
          total_tickets: ::AfterSaleTicket.where(merchant_id: current_merchant.id).count
        }

        # 嵌入配置
        @merchant = current_merchant

        # 最近商品（5个）
        @recent_products = ::Product.by_merchant(current_merchant.id)
          .order(created_at: :desc)
          .limit(5)

        # 待处理工单（待接受 + 处理中的工单）
        @pending_tickets = ::AfterSaleTicket.where(merchant_id: current_merchant.id)
          .where(status: %w[pending processing])
          .order(created_at: :desc)
          .limit(10)

        render :show
      end
    end
  end
end
