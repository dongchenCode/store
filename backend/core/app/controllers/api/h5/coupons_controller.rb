# frozen_string_literal: true

module Api
  module H5
    class CouponsController < BaseController
      before_action :set_merchant
      before_action :set_coupon, only: [:show, :receive]

      # GET /api/h5/coupons
      # 获取可领取的优惠券列表
      def index
        @coupons = @merchant.coupons
                           .active_coupons
                           .available
                           .order(created_at: :desc)
                           .page(pagination_params[:page])
                           .per(pagination_params[:per_page])

        # 预加载用户已领取每张优惠券的数量
        coupon_ids = @coupons.map(&:id)
        @user_received_counts = current_user.user_coupons
                                            .where(coupon_id: coupon_ids)
                                            .group(:coupon_id)
                                            .count
      end

      # GET /api/h5/coupons/:id
      def show
        # Renders show.json.jbuilder
      end

      # POST /api/h5/coupons/:id/receive
      # 领取优惠券
      def receive
        unless @coupon.can_receive?(current_user)
          render_error(message: '该优惠券不可领取')
          return
        end

        @user_coupon = UserCoupon.receive_coupon(user: current_user, coupon: @coupon)
        # Renders receive.json.jbuilder
      end

      # GET /api/h5/my_coupons
      # 获取我的优惠券
      def my_coupons
        @user_coupons = current_user.user_coupons
                                    .includes(:coupon)
                                    .order(created_at: :desc)

        case params[:status].to_s
        when 'unused'
          @user_coupons = @user_coupons.unused_coupons
        when 'used'
          @user_coupons = @user_coupons.used_coupons
        when 'expired'
          @user_coupons = @user_coupons.expired_coupons
        end

        @user_coupons = @user_coupons.page(pagination_params[:page])
                                     .per(pagination_params[:per_page])
        # Renders my_coupons.json.jbuilder
      end

      # POST /api/h5/available_coupons
      # 获取当前订单可用的优惠券
      def available_coupons
        cart_amount = BigDecimal(params[:product_amount].to_s)
        product_ids = params[:product_ids] || []

        # 获取商品信息（用于验证使用范围）
        products = Product.where(:_id.in => product_ids).to_a
        product_categories = products.map(&:category_path).compact

        @available_coupons = current_user.user_coupons
                                         .available
                                         .includes(:coupon)
                                         .select do |uc|
          uc.applicable?(amount: cart_amount, product_ids: product_ids, category_paths: product_categories)
        end
        # Renders available_coupons.json.jbuilder
      end

      private

      def set_coupon
        @coupon = @merchant.coupons.find(params[:id])
      end

      def set_merchant
        merchant_code = request.headers['X-Merchant-Code'] || params[:merchant_code]

        if merchant_code.blank?
          render_error(message: '缺少商户标识', status: :bad_request)
          return
        end

        @merchant = ::Merchant.find_by!(code: merchant_code)
      rescue ActiveRecord::RecordNotFound
        render_error(message: '商户不存在', status: :not_found)
      end
    end
  end
end
