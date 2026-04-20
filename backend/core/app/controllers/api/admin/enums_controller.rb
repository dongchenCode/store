# frozen_string_literal: true

module Api
  module Admin
    class EnumsController < BaseController
      # GET /api/admin/enums
      # 返回管理端需要的所有枚举选项
      def show
        render json: {
          success: true,
          message: '获取枚举选项成功',
          data: {
            # 订单状态
            order_statuses: Order.status_options_for_select,
            # 发货类型
            order_shipping_types: Order.shipping_type_options_for_select,
            # 售后工单类型
            after_sale_ticket_request_types: AfterSaleTicket.request_type_options_for_select,
            # 售后工单状态
            after_sale_ticket_statuses: AfterSaleTicket.status_options_for_select,
            # 售后处理方式
            after_sale_ticket_resolution_types: AfterSaleTicket.resolution_type_options_for_select,
            # 交易类型
            payment_transaction_types: PaymentTransaction.transaction_type_options_for_select,
            # 交易状态
            payment_transaction_statuses: PaymentTransaction.status_options_for_select,
            # 支付方式
            payment_methods: PaymentTransaction.payment_method_options_for_select,
            # 优惠券类型
            coupon_types: Coupon.coupon_type_options_for_select,
            # 优惠券状态
            coupon_statuses: Coupon.status_options_for_select,
            # 优惠券范围类型
            coupon_scope_types: Coupon.scope_type_options_for_select,
            # 用户优惠券状态
            user_coupon_statuses: UserCoupon.status_options_for_select,
            # 商户状态
            merchant_statuses: ::Merchant.status_options_for_select,
            # 商品状态（自定义，非 enum）
            product_statuses: [
              { text: '草稿', value: 'draft' },
              { text: '待审核', value: 'pending_review' },
              { text: '已上架', value: 'active' },
              { text: '已下架', value: 'inactive' },
              { text: '已禁用', value: 'banned' }
            ]
          },
          meta: {
            request_id: ApiResponse.request_id,
            timestamp: ApiResponse.timestamp.iso8601
          }
        }
      end
    end
  end
end
