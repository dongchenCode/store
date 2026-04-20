# frozen_string_literal: true

module Api
  module Admin
    class DashboardController < BaseController
      # GET /api/admin/dashboard
      def show
        # 统计数据
        @stats = {
          total_merchants: ::Merchant.count,
          total_merchant_users: ::MerchantUser.count,
          active_products: ::Product.active.count,
          pending_products: ::Product.pending.count,
          banned_products: ::Product.where(status: 'banned').count,
          total_categories: ::Category.count,
          total_orders: ::Order.count,
          total_tickets: ::AfterSaleTicket.count,
          total_customers: ::MerchantCustomer.count
        }

        # 最近售后工单（5个）
        @recent_tickets = ::AfterSaleTicket.includes(:order)
                                           .order(created_at: :desc)
                                           .limit(5)

        # 待审核商品（5个）
        @pending_products = ::Product.pending
                                      .order(created_at: :desc)
                                      .limit(5)

        # 预加载商户信息
        merchant_ids = @pending_products.map(&:merchant_id).compact.uniq
        @merchants_map = ::Merchant.where(id: merchant_ids).index_by(&:id)

        render :show
      end
    end
  end
end
