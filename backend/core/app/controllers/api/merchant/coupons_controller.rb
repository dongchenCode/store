# frozen_string_literal: true

module Api
  module Merchant
    class CouponsController < BaseController
      before_action :set_coupon, only: [:show, :update, :destroy, :activate, :pause, :finish, :distribute]

      # GET /api/merchant/coupons
      def index
        @coupons = current_merchant.coupons

        # 筛选
        @coupons = @coupons.where(status: params[:status]) if params[:status].present?
        @coupons = @coupons.where(coupon_type: params[:coupon_type]) if params[:coupon_type].present?
        @coupons = @coupons.where(scene: params[:scene]) if params[:scene].present?

        @coupons = @coupons.order(created_at: :desc)
                           .page(pagination_params[:page])
                           .per(pagination_params[:per_page])
        # Renders index.json.jbuilder
      end

      # GET /api/merchant/coupons/:id
      def show
        # Renders show.json.jbuilder
      end

      # POST /api/merchant/coupons
      def create
        @coupon = current_merchant.coupons.build(coupon_params)

        if @coupon.save
          render 'create', status: :created
        else
          render_error(message: '优惠券创建失败', errors: @coupon.errors.full_messages)
        end
      end

      # PATCH/PUT /api/merchant/coupons/:id
      def update
        if @coupon.status_active?
          render_error(message: '进行中的优惠券不可修改')
          return
        end

        if @coupon.update(coupon_params)
          render 'update'
        else
          render_error(message: '优惠券更新失败', errors: @coupon.errors.full_messages)
        end
      end

      # DELETE /api/merchant/coupons/:id
      def destroy
        unless @coupon.status_draft?
          render_error(message: '只能删除草稿状态的优惠券')
          return
        end

        @coupon.destroy
        # Renders destroy.json.jbuilder
      end

      # POST /api/merchant/coupons/:id/activate
      def activate
        unless @coupon.status_draft? || @coupon.status_paused?
          render_error(message: '只能激活草稿或暂停状态的优惠券')
          return
        end

        @coupon.update!(status: :active)
        # Renders activate.json.jbuilder
      end

      # POST /api/merchant/coupons/:id/pause
      def pause
        unless @coupon.status_active?
          render_error(message: '只能暂停进行中的优惠券')
          return
        end

        @coupon.update!(status: :paused)
        # Renders pause.json.jbuilder
      end

      # POST /api/merchant/coupons/:id/finish
      def finish
        if @coupon.status_finished?
          render_error(message: '优惠券已结束')
          return
        end

        @coupon.update!(status: :finished)
        # Renders finish.json.jbuilder
      end

      # POST /api/merchant/coupons/:id/distribute
      # 定向发放优惠券给指定用户
      def distribute
        user_ids = params[:user_ids]
        skip_limit = params[:skip_limit] == true || params[:skip_limit] == 'true'

        if user_ids.blank? || !user_ids.is_a?(Array)
          render_error(message: '请选择要发放的用户')
          return
        end

        # 验证用户是否属于该商户的客户（user_ids 实际是 user_no 数组）
        valid_user_nos = current_merchant.customers.where(user_no: user_ids).pluck(:user_no)
        if valid_user_nos.empty?
          render_error(message: '所选用户不是您的客户')
          return
        end

        @results = UserCoupon.batch_distribute(
          user_ids: valid_user_nos,
          coupon: @coupon,
          skip_limit: skip_limit
        )

        # Renders distribute.json.jbuilder
      end

      private

      def set_coupon
        @coupon = current_merchant.coupons.find(params[:id])
      end

      def coupon_params
        params.require(:coupon).permit(
          :name,
          :description,
          :coupon_type,
          :discount_amount,
          :discount_rate,
          :min_amount,
          :max_discount,
          :scope_type,
          :total_quantity,
          :per_user_limit,
          :validity_type,
          :valid_from,
          :valid_until,
          :valid_days,
          :scene,
          :stackable,
          scope_data: {}
        )
      end
    end
  end
end
