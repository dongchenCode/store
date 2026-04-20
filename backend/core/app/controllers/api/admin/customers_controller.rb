# frozen_string_literal: true

module Api
  module Admin
    class CustomersController < BaseController
      # GET /api/admin/customers
      def index
        @customers = User.includes(:addresses).order(created_at: :desc)

        # 关键词搜索
        if params[:keyword].present?
          @customers = @customers.where(
            'name ILIKE :keyword OR email ILIKE :keyword OR phone ILIKE :keyword',
            keyword: "%#{params[:keyword]}%"
          )
        end

        # 状态筛选
        @customers = @customers.where(status: params[:status]) if params[:status].present?

        # 是否有订单筛选
        if params[:has_orders].present?
          if ActiveModel::Type::Boolean.new.cast(params[:has_orders])
            @customers = @customers.joins(:orders).distinct
          else
            @customers = @customers.left_joins(:orders).where(orders: { id: nil })
          end
        end

        # 分页
        @customers = @customers.page(pagination_params[:page]).per(pagination_params[:per_page])
      end

      # GET /api/admin/customers/:user_no
      def show
        @customer = User.find_by!(user_no: params[:user_no])
      end

      # GET /api/admin/customers/:user_no/orders
      def orders
        @customer = User.find_by!(user_no: params[:user_no])
        @orders = @customer.orders.includes(:merchant, :order_items).order(created_at: :desc)

        # 分页
        @orders = @orders.page(pagination_params[:page]).per(pagination_params[:per_page])
      end

      # GET /api/admin/customers/:user_no/merchant_relations
      def merchant_relations
        @customer = User.find_by!(user_no: params[:user_no])
        @merchant_customers = @customer.merchant_customers.includes(:merchant).order(last_order_at: :desc)
      end

      # GET /api/admin/customers/:user_no/coupons
      def coupons
        @customer = User.find_by!(user_no: params[:user_no])
        @user_coupons = @customer.user_coupons
                                  .includes(coupon: :merchant)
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

        # 商户筛选
        if params[:merchant_id].present?
          @user_coupons = @user_coupons.where(coupons: { merchant_id: params[:merchant_id] })
        end

        # 分页
        @user_coupons = @user_coupons.page(pagination_params[:page]).per(pagination_params[:per_page])
      end

      # POST /api/admin/customers/:user_no/toggle_status
      def toggle_status
        @customer = User.find_by!(user_no: params[:user_no])
        new_status = @customer.active? ? :inactive : :active

        if @customer.update(status: new_status)
          render :show
        else
          render_error(
            message: 'Toggle status failed',
            errors: @customer.errors.full_messages,
            status: :unprocessable_content
          )
        end
      end
    end
  end
end
