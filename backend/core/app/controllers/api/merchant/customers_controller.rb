# frozen_string_literal: true

module Api
  module Merchant
    class CustomersController < BaseController
      # GET /api/merchant/customers
      def index
        @customers = current_merchant.merchant_customers
                                     .includes(:user)
                                     .order(last_order_at: :desc)

        # 关键词搜索
        if params[:keyword].present?
          @customers = @customers.joins(:user).where(
            'users.name ILIKE :keyword OR users.email ILIKE :keyword OR users.phone ILIKE :keyword',
            keyword: "%#{params[:keyword]}%"
          )
        end

        # 分页
        @customers = @customers.page(pagination_params[:page]).per(pagination_params[:per_page])
      end

      # GET /api/merchant/customers/:user_no
      def show
        @merchant_customer = current_merchant.merchant_customers
                                              .includes(:user)
                                              .find_by!(user_no: params[:user_no])
      end

      # POST /api/merchant/customers/:user_no/upgrade_to_distributor
      # 将客户升级为分销商
      def upgrade_to_distributor
        user = User.find_by!(user_no: params[:user_no])
        # 验证用户是否是当前商户的客户
        unless current_merchant.merchant_customers.exists?(user_no: params[:user_no])
          return render_error(message: '该用户不是您的客户', status: :not_found)
        end

        if user.is_distributor?
          return render_error(message: '该客户已经是分销商', status: :unprocessable_content)
        end

        user.update!(
          is_distributor: true,
          distributor_activated_at: Time.current,
          invitation_code: SecureRandom.hex(4).upcase
        )

        render_success(message: '客户已升级为分销商')
      end

      # GET /api/merchant/customers/:user_no/orders
      def orders
        @customer = User.find_by!(user_no: params[:user_no])
        # 验证用户是否是当前商户的客户
        unless current_merchant.merchant_customers.exists?(user_no: params[:user_no])
          return render_error(message: '该用户不是您的客户', status: :not_found)
        end
        @orders = current_merchant.orders
                                  .includes(:order_items)
                                  .where(user_no: params[:user_no])
                                  .order(created_at: :desc)

        # 分页
        @orders = @orders.page(pagination_params[:page]).per(pagination_params[:per_page])
      end

      # GET /api/merchant/customers/:user_no/coupons
      def coupons
        @customer = User.find_by!(user_no: params[:user_no])
        # 验证用户是否是当前商户的客户
        unless current_merchant.merchant_customers.exists?(user_no: params[:user_no])
          return render_error(message: '该用户不是您的客户', status: :not_found)
        end
        @user_coupons = @customer.user_coupons
                                  .includes(:coupon)
                                  .where(coupons: { merchant_id: current_merchant.id })
                                  .order(created_at: :desc)

        # 状态筛选
        case params[:status].to_s
        when 'unused'
          @user_coupons = @user_coupons.unused_coupons
        when 'used'
          @user_coupons = @user_coupons.used_coupons
        when 'expired'
          @user_coupons = @user_coupons.expired_coupons
        end

        # 分页
        @user_coupons = @user_coupons.page(pagination_params[:page]).per(pagination_params[:per_page])
      end
    end
  end
end
